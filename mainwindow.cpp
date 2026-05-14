#include "mainwindow.h"

#include "alarmhistoryservice.h"
#include "authservice.h"
#include "datachartservice.h"
#include "devicecanvasscene.h"
#include "historydataservice.h"
#include "operationlogservice.h"
#include "trashprocessbackend.h"
#include "ui_mainwindow.h"
#include "userinfodialog.h"

#include <QDir>

// 初始化主界面、QML 上下文对象、后台服务和设备拖拽画布。
MainWindow::MainWindow(AuthService *authService, QWidget *parent)
    : QMainWindow(parent)
    , ui(new Ui::MainWindow)
    , m_authService(authService)
{
    ui->setupUi(this);
    pc = new pumpControl(this);
    vc = new valveControl(this);
    wl = new waterLevel(this);
    bs = new buttonsignal(this);
    m_alarmHistoryService = new AlarmHistoryService(this);
    m_dataChartService = new DataChartService(this);
    m_historyDataService = new HistoryDataService(this);
    m_trashProcessBackend = new TrashProcessBackend(this);
    m_operationLogService = m_trashProcessBackend->operationLogService();
    ud = new userInfoDialog(m_authService, this);
    odd = new outputDataDialog(m_trashProcessBackend, this);

    iconListModel = new QStandardItemModel(this);
    QStandardItem *item1 = new QStandardItem("水泵");
    item1->setIcon(QIcon(":/devicePic/Pump.png"));
    item1->setData(QStringLiteral(":/devicePic/Pump.png"), Qt::UserRole + 1);
    iconListModel->appendRow(item1);
    QStandardItem *item2 = new QStandardItem("阀门");
    item2->setIcon(QIcon(":/devicePic/PipeValve.png"));
    item2->setData(QStringLiteral(":/devicePic/PipeValve.png"), Qt::UserRole + 1);
    iconListModel->appendRow(item2);
    QStandardItem *item3 = new QStandardItem("铁碳塔");
    item3->setIcon(QIcon(":/devicePic/IronCarbonTower.png"));
    item3->setData(QStringLiteral(":/devicePic/IronCarbonTower.png"), Qt::UserRole + 1);
    iconListModel->appendRow(item3);
    QStandardItem *item4 = new QStandardItem("MBR反应器");
    item4->setIcon(QIcon(":/devicePic/MbrReactor.png"));
    item4->setData(QStringLiteral(":/devicePic/MbrReactor.png"), Qt::UserRole + 1);
    iconListModel->appendRow(item4);
    QStandardItem *item5 = new QStandardItem("UASB反应器");
    item5->setIcon(QIcon(":/devicePic/UasbCreator.png"));
    item5->setData(QStringLiteral(":/devicePic/UasbCreator.png"), Qt::UserRole + 1);
    iconListModel->appendRow(item5);
    QStandardItem *item6 = new QStandardItem("加热器");
    item6->setIcon(QIcon(":/devicePic/WaterHeater.png"));
    item6->setData(QStringLiteral(":/devicePic/WaterHeater.png"), Qt::UserRole + 1);
    iconListModel->appendRow(item6);
    QStandardItem *item7 = new QStandardItem("储水池");
    item7->setIcon(QIcon(":/devicePic/WaterTank.png"));
    item7->setData(QStringLiteral(":/devicePic/WaterTank.png"), Qt::UserRole + 1);
    iconListModel->appendRow(item7);
    QStandardItem *item8 = new QStandardItem("光催化解反应器");
    item8->setIcon(QIcon(":/devicePic/LightGenerator.png"));
    item8->setData(QStringLiteral(":/devicePic/LightGenerator.png"), Qt::UserRole + 1);
    iconListModel->appendRow(item8);





    ui->quickWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);
    ui->quickWidget->rootContext()->setContextProperty("Backend", wl);
    ui->quickWidget->rootContext()->setContextProperty("valveControl", vc);
    ui->quickWidget->rootContext()->setContextProperty("pumpControl", pc);
    ui->quickWidget->rootContext()->setContextProperty("buttonSignal", bs);
    ui->quickWidget->rootContext()->setContextProperty("alarmHistoryService", m_alarmHistoryService);
    ui->quickWidget->rootContext()->setContextProperty("dataChartService", m_dataChartService);
    ui->quickWidget->rootContext()->setContextProperty("historyDataService", m_historyDataService);
    ui->quickWidget->rootContext()->setContextProperty("trashProcessBackend", m_trashProcessBackend);
    ui->quickWidget->rootContext()->setContextProperty("operationLogService", m_operationLogService);

    ui->quickWidget->setSource(QUrl("qrc:/PlayGround/mainPage.qml"));

    ui->listView->setViewMode(QListView::IconMode);
    ui->listView->setResizeMode(QListView::Adjust);
    ui->listView->setSpacing(10);
    ui->listView->setMovement(QListView::Static);
    ui->listView->setIconSize(QSize(100, 100));
    ui->listView->setDragEnabled(true);
    ui->listView->setDragDropMode(QAbstractItemView::DragOnly);
    ui->listView->setDefaultDropAction(Qt::CopyAction);
    ui->listView->setSelectionMode(QAbstractItemView::SingleSelection);

    ui->listView->setModel(iconListModel);

    QWidget *oldGraphicsView = ui->graphicsView;
    DeviceCanvasView *deviceCanvas = new DeviceCanvasView(ui->splitter_2);
    deviceCanvas->setObjectName(QStringLiteral("graphicsView"));
    deviceCanvas->setSizePolicy(oldGraphicsView->sizePolicy());
    deviceCanvas->setMinimumSize(oldGraphicsView->minimumSize());
    oldGraphicsView->setParent(nullptr);
    ui->splitter_2->insertWidget(0, deviceCanvas);
    ui->splitter_2->insertWidget(1, ui->listView);
    ui->splitter_2->setChildrenCollapsible(false);
    ui->splitter_2->setStretchFactor(0, 7);
    ui->splitter_2->setStretchFactor(1, 3);
    ui->splitter_2->setSizes(QList<int>() << 1400 << 600);
    ui->graphicsView = deviceCanvas;
    delete oldGraphicsView;
    deviceCanvas->show();


    initializeLogSavePath();
    initializeSettingSavePath();
    ui->savePathlabel->setText(logSavePathUrl.toLocalFile());
    ui->settingPathlabel->setText(settingSavePathUrl.toLocalFile());

    connect(vc, &valveControl::flowChanged, [&]() {
        wl->setFlowing(vc->getFlow());
    });
    connect(pc, &pumpControl::status1Changed, [&]() {
        wl->setPowered(pc->getStatus1());
    });
    connect(ui->pacAddButton, &QPushButton::clicked,
            this, &MainWindow::handlePacAddClicked);
    connect(ui->pamAddButton, &QPushButton::clicked,
            this, &MainWindow::handlePamAddClicked);
    connect(ui->carbonAddButton, &QPushButton::clicked,
            this, &MainWindow::handleCarbonAddClicked);
    connect(ui->autoModelButton, &QPushButton::clicked,
            this, &MainWindow::handleAutoModeClicked);
    connect(ui->handleModeButton, &QPushButton::clicked,
            this, &MainWindow::handleManualModeClicked);
    connect(ui->totalEleButton, &QPushButton::clicked,
            this, &MainWindow::handleTotalPowerClicked);
    connect(ui->step1EleButton, &QPushButton::clicked,
            this, &MainWindow::handleTrashZonePowerClicked);
    connect(ui->step2EleButton, &QPushButton::clicked,
            this, &MainWindow::handleFacZonePowerClicked);
    connect(m_trashProcessBackend, &TrashProcessBackend::snapshotChanged,
            this, &MainWindow::syncControlPanel);
    connect(m_trashProcessBackend, &TrashProcessBackend::alarmHistoryChanged,
            m_alarmHistoryService, &AlarmHistoryService::refresh);
    connect(ui->stackedWidget,&QStackedWidget::currentChanged,this,[=](){
        if(ui->stackedWidget->currentIndex() == 0)
        {
            ui->quickWidget->setVisible(true);
        }else{
            ui->quickWidget->setVisible(false);
        }
    });
    syncControlPanel();
}

// 释放主窗口 UI 对象。
MainWindow::~MainWindow()
{
    delete ui;
}

// 记录当前登录用户编号，并同步到后台日志上下文。
void MainWindow::setUid(QString uid)
{
    m_uid = uid;
    m_trashProcessBackend->setCurrentOperatorUserId(uid);
}

// 缓存当前登录用户名。
void MainWindow::setUname(QString uname)
{
    m_uname = uname;
}

// 返回当前登录用户编号。
QString MainWindow::getUid()
{
    return m_uid;
}

// 切回主界面首页页签。
void MainWindow::goHomePage()
{
    ui->stackedWidget->setCurrentWidget(ui->page);
}

// 菜单动作切换到数据看板页。
void MainWindow::on_action1_triggered()
{
    goHomePage();
    bs->trigerChartLine();
}

// 菜单动作切换到总流程页。
void MainWindow::on_action_triggered()
{
    goHomePage();
    bs->trigerWaterStepAll();
}

// 菜单动作切换到生化处理页。
void MainWindow::on_action_3_triggered()
{
    goHomePage();
    bs->trigerTrashStep();
}

// 菜单动作切换到高级处理页。
void MainWindow::on_action_4_triggered()
{
    goHomePage();
    bs->trigerFacStep();
}

// 菜单动作切换到历史趋势页。
void MainWindow::on_action_5_triggered()
{
    goHomePage();
    bs->trigerHistoryData();
}

// 菜单动作切换到告警历史页。
void MainWindow::on_action_7_triggered()
{
    goHomePage();
    bs->trigerAlarmHistory();
}

// 打开用户信息对话框并注入当前 uid。
void MainWindow::on_action_2_triggered()
{
    ud->setUid(m_uid);
    ud->show();
    qDebug() << ud->getUid();
}

// 菜单动作切换到日志展示页。
void MainWindow::on_action_13_triggered()
{
    goHomePage();
    bs->trigerLogDisplay();
}

// 关闭主窗口。
void MainWindow::on_action_6_triggered()
{
    close();
}

// 手动补充 PAC 并记录操作日志。
void MainWindow::handlePacAddClicked()
{
    m_trashProcessBackend->appendOperationLog(QStringLiteral("PAC加料"));
    m_trashProcessBackend->setChemicalLevel(QStringLiteral("pacLevel"), 80.0);
}

// 手动补充 PAM 并记录操作日志。
void MainWindow::handlePamAddClicked()
{
    m_trashProcessBackend->appendOperationLog(QStringLiteral("PAM加料"));
    m_trashProcessBackend->setChemicalLevel(QStringLiteral("pamLevel"), 80.0);
}

// 手动补充碳源并记录操作日志。
void MainWindow::handleCarbonAddClicked()
{
    m_trashProcessBackend->appendOperationLog(QStringLiteral("碳源加料"));
    m_trashProcessBackend->setChemicalLevel(QStringLiteral("carbonLevel"), 80.0);
}

// 切换到自动补料模式，后续由快照同步逻辑自动回补液位。
void MainWindow::handleAutoModeClicked()
{
    if (m_autoModeEnabled) {
        syncControlPanel();
        return;
    }

    m_autoModeEnabled = true;
    m_trashProcessBackend->appendOperationLog(QStringLiteral("切换为自动模式"));
    syncControlPanel();
}

// 切换到手动补料模式。
void MainWindow::handleManualModeClicked()
{
    if (!m_autoModeEnabled) {
        syncControlPanel();
        return;
    }

    m_autoModeEnabled = false;
    m_trashProcessBackend->appendOperationLog(QStringLiteral("切换为手动模式"));
    syncControlPanel();
}

// 根据当前快照切换总电源。
void MainWindow::handleTotalPowerClicked()
{
    const bool totalPowerOn = m_trashProcessBackend->snapshot().value(QStringLiteral("totalPowerOn"), true).toBool();
    m_trashProcessBackend->setTotalPower(!totalPowerOn);
}

// 总电源开启时才允许切换生化区电源。
void MainWindow::handleTrashZonePowerClicked()
{
    const QVariantMap snapshot = m_trashProcessBackend->snapshot();
    const bool totalPowerOn = snapshot.value(QStringLiteral("totalPowerOn"), true).toBool();
    if (!totalPowerOn) {
        syncControlPanel();
        return;
    }

    const bool trashZonePowerOn = snapshot.value(QStringLiteral("trashZonePowerOn"), true).toBool();
    m_trashProcessBackend->setTrashZonePower(!trashZonePowerOn);
}

// 总电源开启时才允许切换高级处理区电源。
void MainWindow::handleFacZonePowerClicked()
{
    const QVariantMap snapshot = m_trashProcessBackend->snapshot();
    const bool totalPowerOn = snapshot.value(QStringLiteral("totalPowerOn"), true).toBool();
    if (!totalPowerOn) {
        syncControlPanel();
        return;
    }

    const bool facZonePowerOn = snapshot.value(QStringLiteral("facZonePowerOn"), true).toBool();
    m_trashProcessBackend->setFacZonePower(!facZonePowerOn);
}

// 自动模式下当药剂低于阈值时自动回补，并刷新面板状态。
void MainWindow::syncControlPanel()
{
    const QVariantMap snapshot = m_trashProcessBackend->snapshot();
    const double pacLevel = snapshot.value(QStringLiteral("pacLevel"), 76.0).toDouble();
    const double pamLevel = snapshot.value(QStringLiteral("pamLevel"), 63.0).toDouble();
    const double carbonLevel = snapshot.value(QStringLiteral("carbonLevel"), 66.0).toDouble();

    if (m_autoModeEnabled) {
        if (pacLevel <= 25.0) {
            m_trashProcessBackend->setChemicalLevel(QStringLiteral("pacLevel"), 80.0);
        }
        if (pamLevel <= 25.0) {
            m_trashProcessBackend->setChemicalLevel(QStringLiteral("pamLevel"), 80.0);
        }
        if (carbonLevel <= 25.0) {
            m_trashProcessBackend->setChemicalLevel(QStringLiteral("carbonLevel"), 80.0);
        }
    }

    updateControlPanelUi();
}

// 根据快照和模式状态刷新按钮文案与可用性。
void MainWindow::updateControlPanelUi()
{
    const QVariantMap snapshot = m_trashProcessBackend->snapshot();
    const bool totalPowerOn = snapshot.value(QStringLiteral("totalPowerOn"), true).toBool();
    const bool trashZonePowerOn = totalPowerOn && snapshot.value(QStringLiteral("trashZonePowerOn"), true).toBool();
    const bool facZonePowerOn = totalPowerOn && snapshot.value(QStringLiteral("facZonePowerOn"), true).toBool();

    ui->autoModelButton->setText(m_autoModeEnabled ? QStringLiteral("自动模式: 开")
                                                   : QStringLiteral("自动模式"));
    ui->handleModeButton->setText(!m_autoModeEnabled ? QStringLiteral("手动模式: 开")
                                                     : QStringLiteral("手动模式"));
    ui->pacAddButton->setEnabled(!m_autoModeEnabled);
    ui->pamAddButton->setEnabled(!m_autoModeEnabled);
    ui->carbonAddButton->setEnabled(!m_autoModeEnabled);

    ui->totalEleButton->setText(totalPowerOn ? QStringLiteral("总电源: 开")
                                             : QStringLiteral("总电源: 关"));
    ui->step1EleButton->setEnabled(totalPowerOn);
    ui->step2EleButton->setEnabled(totalPowerOn);
    ui->step1EleButton->setText(trashZonePowerOn
                                ? QStringLiteral("生物-化学处理区: 开")
                                : QStringLiteral("生物-化学处理区: 关"));
    ui->step2EleButton->setText(facZonePowerOn
                                ? QStringLiteral("纳滤反渗透处理区: 开")
                                : QStringLiteral("纳滤反渗透处理区: 关"));
}

// 打开生化段数据导出窗口。
void MainWindow::on_action_9_triggered()
{
    odd->setExportCategory(outputDataDialog::BiochemicalStageExport);
    odd->show();
    odd->raise();
    odd->activateWindow();
}

// 打开纳滤反渗透段数据导出窗口。
void MainWindow::on_action_10_triggered()
{
    odd->setExportCategory(outputDataDialog::NanoFiltrationExport);
    odd->show();
    odd->raise();
    odd->activateWindow();
}

// 打开关键指标导出窗口。
void MainWindow::on_action_8_triggered()
{
    odd->setExportCategory(outputDataDialog::KeyDataExport);
    odd->show();
    odd->raise();
    odd->activateWindow();
}

// 选择新的日志输出路径并通知后台日志服务。
void MainWindow::on_action_12_triggered()
{
    const QUrl tempUrl = QFileDialog::getSaveFileUrl(
                this,
                QStringLiteral("选择日志保存文件"),
                logSavePathUrl,
                QStringLiteral("Log Files (*.log);;All Files (*)"));
    if (!tempUrl.isEmpty()) {
        logSavePathUrl = tempUrl;
        m_trashProcessBackend->setLogSavePathUrl(logSavePathUrl);
        QMessageBox::information(this,
                                 QStringLiteral("修改"),
                                 QStringLiteral("日志保存路径已修改"));
        ui->savePathlabel->setText(logSavePathUrl.toLocalFile());
    }
}

// 初始化默认日志保存路径为项目根目录下的日志文件。
void MainWindow::initializeLogSavePath()
{
    const QString projectRoot = QString::fromUtf8(PROJECT_ROOT_PATH);
    const QString defaultLogPath = QDir(projectRoot).filePath(QStringLiteral("operation_logs.log"));
    logSavePathUrl = QUrl::fromLocalFile(defaultLogPath);
    m_trashProcessBackend->setLogSavePathUrl(logSavePathUrl);
}

// 初始化默认配置文件保存路径。
void MainWindow::initializeSettingSavePath()
{
    const QString projectRoot = QString::fromUtf8(PROJECT_ROOT_PATH);
    const QString defaultSettingPath = QDir(projectRoot).filePath(QStringLiteral("config.ini"));
    settingSavePathUrl = QUrl::fromLocalFile(defaultSettingPath);
}

// 选择配置保存位置后，把模式、电源和画布布局写入 ini。
void MainWindow::on_action_14_triggered()
{
    const QUrl selectedUrl = QFileDialog::getSaveFileUrl(
                this,
                QStringLiteral("选择配置文件保存位置"),
                settingSavePathUrl,
                QStringLiteral("INI Files (*.ini);;All Files (*)"));
    if (selectedUrl.isEmpty()) {
        return;
    }

    settingSavePathUrl = selectedUrl;
    const QString configPath = settingSavePathUrl.toLocalFile();
    QSettings setting(configPath, QSettings::IniFormat);

    setting.beginGroup(QStringLiteral("operationMode"));
    setting.setValue(QStringLiteral("autoModeEnabled"), m_autoModeEnabled);
    setting.endGroup();

    const QVariantMap snapshot = m_trashProcessBackend->snapshot();
    setting.beginGroup(QStringLiteral("powerManagement"));
    setting.setValue(QStringLiteral("totalPowerOn"),
                     snapshot.value(QStringLiteral("totalPowerOn"), true).toBool());
    setting.setValue(QStringLiteral("trashZonePowerOn"),
                     snapshot.value(QStringLiteral("trashZonePowerOn"), true).toBool());
    setting.setValue(QStringLiteral("facZonePowerOn"),
                     snapshot.value(QStringLiteral("facZonePowerOn"), true).toBool());
    setting.endGroup();

    setting.beginGroup(QStringLiteral("filePathManagement"));
    setting.setValue(QStringLiteral("logSavePath"), logSavePathUrl.toLocalFile());
    setting.setValue(QStringLiteral("settingFilePath"), settingSavePathUrl.toLocalFile());
    setting.endGroup();

    saveCanvasToSettings(setting);
    setting.sync();

    ui->settingPathlabel->setText(settingSavePathUrl.toLocalFile());
    QMessageBox::information(this,
                             QStringLiteral("成功"),
                             QStringLiteral("配置文件保存成功"));
}

// 从 ini 恢复模式、电源、路径和设备画布布局。
void MainWindow::on_action_11_triggered()
{
    const QUrl selectedUrl = QFileDialog::getOpenFileUrl(
                this,
                QStringLiteral("选择要加载的配置文件"),
                settingSavePathUrl,
                QStringLiteral("INI Files (*.ini);;All Files (*)"));
    if (selectedUrl.isEmpty()) {
        return;
    }

    const QString configPath = selectedUrl.toLocalFile();
    QSettings setting(configPath, QSettings::IniFormat);

    setting.beginGroup(QStringLiteral("operationMode"));
    m_autoModeEnabled = setting.value(QStringLiteral("autoModeEnabled"), false).toBool();
    setting.endGroup();

    setting.beginGroup(QStringLiteral("powerManagement"));
    const bool totalPowerOn = setting.value(QStringLiteral("totalPowerOn"), true).toBool();
    const bool trashZonePowerOn = setting.value(QStringLiteral("trashZonePowerOn"), true).toBool();
    const bool facZonePowerOn = setting.value(QStringLiteral("facZonePowerOn"), true).toBool();
    setting.endGroup();

    setting.beginGroup(QStringLiteral("filePathManagement"));
    const QString logSavePath = setting.value(QStringLiteral("logSavePath"),
                                              logSavePathUrl.toLocalFile()).toString();
    const QString settingFilePath = setting.value(QStringLiteral("settingFilePath"),
                                                  configPath).toString();
    setting.endGroup();

    if (!logSavePath.trimmed().isEmpty()) {
        logSavePathUrl = QUrl::fromLocalFile(logSavePath);
        m_trashProcessBackend->setLogSavePathUrl(logSavePathUrl);
        ui->savePathlabel->setText(logSavePathUrl.toLocalFile());
    }

    settingSavePathUrl = QUrl::fromLocalFile(settingFilePath);
    ui->settingPathlabel->setText(settingSavePathUrl.toLocalFile());

    m_trashProcessBackend->setTotalPower(totalPowerOn);
    m_trashProcessBackend->setTrashZonePower(totalPowerOn && trashZonePowerOn);
    m_trashProcessBackend->setFacZonePower(totalPowerOn && facZonePowerOn);
    loadCanvasFromSettings(setting);
    updateControlPanelUi();

    QMessageBox::information(this,
                             QStringLiteral("成功"),
                             QStringLiteral("配置文件加载成功"));
}

// 切换到设备管理页。
void MainWindow::on_action_15_triggered()
{
    ui->stackedWidget->setCurrentIndex(1);
}

// 把当前设备节点与连线序列化到配置文件。
void MainWindow::saveCanvasToSettings(QSettings &setting) const
{
    const DeviceCanvasView *canvasView = qobject_cast<DeviceCanvasView *>(ui->graphicsView);
    if (!canvasView) {
        return;
    }

    const QVariantList devices = canvasView->saveDevices();
    const QVariantList connections = canvasView->saveConnections();

    setting.beginGroup(QStringLiteral("deviceCanvas"));
    setting.remove(QString());

    setting.beginWriteArray(QStringLiteral("devices"));
    for (int i = 0; i < devices.size(); ++i) {
        const QVariantMap deviceData = devices.at(i).toMap();
        setting.setArrayIndex(i);
        setting.setValue(QStringLiteral("id"), deviceData.value(QStringLiteral("id")).toString());
        setting.setValue(QStringLiteral("name"), deviceData.value(QStringLiteral("name")).toString());
        setting.setValue(QStringLiteral("iconPath"), deviceData.value(QStringLiteral("iconPath")).toString());
        setting.setValue(QStringLiteral("x"), deviceData.value(QStringLiteral("x")).toDouble());
        setting.setValue(QStringLiteral("y"), deviceData.value(QStringLiteral("y")).toDouble());
    }
    setting.endArray();

    setting.beginWriteArray(QStringLiteral("connections"));
    for (int i = 0; i < connections.size(); ++i) {
        const QVariantMap connectionData = connections.at(i).toMap();
        setting.setArrayIndex(i);
        setting.setValue(QStringLiteral("sourceId"), connectionData.value(QStringLiteral("sourceId")).toString());
        setting.setValue(QStringLiteral("targetId"), connectionData.value(QStringLiteral("targetId")).toString());
    }
    setting.endArray();
    setting.endGroup();
}

// 从配置文件恢复设备节点与连线布局。
void MainWindow::loadCanvasFromSettings(QSettings &setting)
{
    DeviceCanvasView *canvasView = qobject_cast<DeviceCanvasView *>(ui->graphicsView);
    if (!canvasView) {
        return;
    }

    setting.beginGroup(QStringLiteral("deviceCanvas"));
    QVariantList devices;
    QVariantList connections;

    const int deviceCount = setting.beginReadArray(QStringLiteral("devices"));
    for (int i = 0; i < deviceCount; ++i) {
        setting.setArrayIndex(i);
        QVariantMap deviceData;
        deviceData.insert(QStringLiteral("id"), setting.value(QStringLiteral("id")).toString());
        deviceData.insert(QStringLiteral("name"), setting.value(QStringLiteral("name")).toString());
        deviceData.insert(QStringLiteral("iconPath"), setting.value(QStringLiteral("iconPath")).toString());
        deviceData.insert(QStringLiteral("x"), setting.value(QStringLiteral("x")).toDouble());
        deviceData.insert(QStringLiteral("y"), setting.value(QStringLiteral("y")).toDouble());
        devices.append(deviceData);
    }
    setting.endArray();

    const int connectionCount = setting.beginReadArray(QStringLiteral("connections"));
    for (int i = 0; i < connectionCount; ++i) {
        setting.setArrayIndex(i);
        QVariantMap connectionData;
        connectionData.insert(QStringLiteral("sourceId"), setting.value(QStringLiteral("sourceId")).toString());
        connectionData.insert(QStringLiteral("targetId"), setting.value(QStringLiteral("targetId")).toString());
        connections.append(connectionData);
    }
    setting.endArray();

    if (devices.isEmpty() && connections.isEmpty()) {
        devices = setting.value(QStringLiteral("devices")).toList();
        connections = setting.value(QStringLiteral("connections")).toList();
    }
    setting.endGroup();

    canvasView->loadCanvas(devices, connections);
}
