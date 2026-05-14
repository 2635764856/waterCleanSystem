#include "outputdatadialog.h"
#include "ui_outputdatadialog.h"

#include <QCheckBox>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QHeaderView>
#include <QMessageBox>
#include <QStandardItem>
#include <QStandardItemModel>
#include <QTableView>
#include <QTextStream>

#include "trashprocessbackend.h"

namespace {
// 供导出预览模型内部使用的额外角色。
enum ExportRoles {
    NameRole = Qt::UserRole + 1,
    AreaRole,
    ValueRole,
    UnitRole,
    KeyRole
};

struct ExportField {
    const char *area;
    const char *name;
    const char *key;
    const char *unit;
    int decimals;
};

// 关键指标导出使用的字段定义表。
const ExportField kKeyDataFields[] = {
    {"全局预览", "入水存储池液位", "overallInletTankLevel", "%", 1},
    {"全局预览", "进水流量", "overallInletFlow", "m3/h", 1},
    {"全局预览", "大型杂质过滤网前后压差", "overallFilterDiff", "kPa", 1},
    {"全局预览", "生化综合处理系统 DO", "overallBiochemDO", "mg/L", 2},
    {"全局预览", "生化综合处理系统 MLSS", "overallBiochemMLSS", "mg/L", 1},
    {"全局预览", "纳滤/反渗透系统进水压力", "overallRoFeedPressure", "MPa", 2},
    {"全局预览", "出水端电导率", "overallOutletConductivity", "uS/cm", 1}
};

// 生化处理段导出使用的字段定义表。
const ExportField kBiochemicalFields[] = {
    {"预处理与加药", "PAC 加药罐", "pacLevel", "%", 1},
    {"预处理与加药", "PAM 加药罐", "pamLevel", "%", 1},
    {"预处理与加药", "调节池液位", "adjustTankLevel", "%", 1},
    {"预处理与加药", "混凝池液位", "coagTankLevel", "%", 1},
    {"预处理与加药", "调节池进水 pH", "inletPH", "pH", 2},
    {"加热与 UASB", "加热器出口水温", "heaterOutletTemp", "°C", 1},
    {"加热与 UASB", "UASB 内部温度", "uasbInternalTemp", "°C", 1},
    {"加热与 UASB", "UASB pH", "uasbPH", "pH", 2},
    {"加热与 UASB", "沼气流量", "biogasFlow", "m3/h", 1},
    {"加热与 UASB", "沼气压力", "biogasPressure", "kPa", 1},
    {"A/O 脱氮", "一级缺氧池 DO", "anoxic1_DO", "mg/L", 2},
    {"A/O 脱氮", "一级好氧池 DO", "aerobic1_DO", "mg/L", 2},
    {"A/O 脱氮", "二级缺氧池 DO", "anoxic2_DO", "mg/L", 2},
    {"A/O 脱氮", "二级好氧池 DO", "aerobic2_DO", "mg/L", 2},
    {"A/O 脱氮", "回流流量", "returnFlow", "m3/h", 1},
    {"A/O 脱氮", "碳源液位", "carbonLevel", "%", 1},
    {"MBR 膜池", "MBR 液位", "mbrLevel", "%", 1},
    {"MBR 膜池", "MLSS", "mlssValue", "mg/L", 1},
    {"MBR 膜池", "曝气流量", "scourAirFlow", "m3/h", 1},
    {"MBR 膜池", "曝气压力", "scourAirPress", "kPa", 1},
    {"MBR 膜池", "产水流量", "permeateFlow", "m3/h", 1},
    {"MBR 膜池", "抽吸负压 TMP", "suctionPressure", "MPa", 3},
    {"MBR 膜池", "清水池液位", "clearWaterLevel", "%", 1}
};

// 纳滤反渗透段导出使用的字段定义表。
const ExportField kNanoFiltrationFields[] = {
    {"NF/RO 进水监控", "泵前压力", "facFeedPrePressure", "MPa", 2},
    {"NF/RO 进水监控", "膜前压力", "facFeedPostPressure", "MPa", 2},
    {"NF/RO 进水监控", "进水流量", "facFeedFlow", "m3/h", 1},
    {"NF/RO 进水监控", "进水电导率", "facFeedConductivity", "uS/cm", 1},
    {"NF/RO 膜组件", "产水流量", "facPermeateFlow", "m3/h", 1},
    {"NF/RO 膜组件", "产水电导率", "facPermeateConductivity", "uS/cm", 1},
    {"NF/RO 膜组件", "浓水流量", "facConcentrateFlow", "m3/h", 1},
    {"NF/RO 膜组件", "浓水压力", "facConcentratePressure", "MPa", 2},
    {"反应与泵送", "高压泵前压力", "facHpPumpPrePressure", "MPa", 2},
    {"反应与泵送", "高压泵后压力", "facHpPumpPostPressure", "MPa", 2},
    {"反应与泵送", "铁碳塔进水 pH", "facTowerInletPH", "pH", 2},
    {"反应与泵送", "铁碳塔出水 ORP", "facTowerOutletORP", "mV", 1},
    {"罐体与出水", "产水罐液位", "facProductTankLevel", "%", 1},
    {"罐体与出水", "回流罐液位", "facRecycleTankLevel", "%", 1},
    {"罐体与出水", "浓缩液罐液位", "facConcentrateTankLevel", "%", 1},
    {"罐体与出水", "过滤器前压力", "facFilterPrePress", "MPa", 2},
    {"罐体与出水", "过滤器后压力", "facFilterPostPress", "MPa", 2},
    {"罐体与出水", "总流量", "facTotalFlowRate", "m3/h", 1},
    {"罐体与出水", "累计流量", "facTotalFlowAcc", "m3", 1},
    {"罐体与出水", "出水 COD", "facOutflowCOD", "mg/L", 1},
    {"罐体与出水", "出水氨氮", "facOutflowNH3N", "mg/L", 1}
};

template <size_t N>
// 按字段配置批量构建预览模型，并保留用户已有勾选状态。
void appendFields(QStandardItemModel *model,
                  const ExportField (&fields)[N],
                  const QVariantMap &snapshot,
                  QString (*formatValue)(const QVariantMap &, const ExportField &),
                  const QHash<QString, Qt::CheckState> &checkStates)
{
    QString currentArea;
    for (size_t i = 0; i < N; ++i) {
        const ExportField &field = fields[i];
        const QString areaText = QString::fromUtf8(field.area);
        if (currentArea != areaText) {
            currentArea = areaText;
            QList<QStandardItem *> headerRow;
            QStandardItem *headerItem = new QStandardItem(currentArea);
            headerItem->setEditable(false);
            QFont headerFont = headerItem->font();
            headerFont.setBold(true);
            headerItem->setFont(headerFont);
            headerItem->setSelectable(false);
            headerRow << headerItem
                      << new QStandardItem
                      << new QStandardItem
                      << new QStandardItem;
            for (int column = 1; column < headerRow.size(); ++column) {
                headerRow[column]->setEditable(false);
                headerRow[column]->setSelectable(false);
            }
            model->appendRow(headerRow);
        }

        QList<QStandardItem *> row;
        QStandardItem *nameItem = new QStandardItem(QString::fromUtf8(field.name));
        QStandardItem *valueItem = new QStandardItem(formatValue(snapshot, field));
        QStandardItem *unitItem = new QStandardItem(QString::fromUtf8(field.unit));
        QStandardItem *checkItem = new QStandardItem;

        nameItem->setEditable(false);
        valueItem->setEditable(false);
        unitItem->setEditable(false);
        checkItem->setEditable(false);
        checkItem->setCheckable(true);
        checkItem->setCheckState(Qt::Checked);

        nameItem->setData(QString::fromUtf8(field.area), AreaRole);
        nameItem->setData(QString::fromUtf8(field.name), NameRole);
        nameItem->setData(valueItem->text(), ValueRole);
        nameItem->setData(QString::fromUtf8(field.unit), UnitRole);
        nameItem->setData(QString::fromLatin1(field.key), KeyRole);

        const QString keyText = QString::fromLatin1(field.key);
        checkItem->setCheckState(checkStates.value(keyText, Qt::Checked));

        row << nameItem << valueItem << unitItem << checkItem;
        model->appendRow(row);
    }
}

// 从快照中读取指定字段并按预设精度格式化。
QString formatSnapshotValue(const QVariantMap &snapshot, const ExportField &field)
{
    return QString::number(snapshot.value(QLatin1String(field.key)).toDouble(), 'f', field.decimals);
}
}

// 初始化导出窗口、表头和快照刷新连接。
outputDataDialog::outputDataDialog(TrashProcessBackend *backend, QWidget *parent) :
    QDialog(parent),
    ui(new Ui::outputDataDialog),
    m_backend(backend),
    m_model(new QStandardItemModel(this))
{
    ui->setupUi(this);

    m_model->setColumnCount(4);
    m_model->setHorizontalHeaderLabels(QStringList()
                                       << QStringLiteral("监测项")
                                       << QStringLiteral("当前值")
                                       << QStringLiteral("单位")
                                       << QStringLiteral("导出"));

    ui->listView->setModel(m_model);
    ui->listView->setAlternatingRowColors(true);
    ui->listView->setSelectionBehavior(QAbstractItemView::SelectRows);
    ui->listView->setSelectionMode(QAbstractItemView::NoSelection);
    ui->listView->setEditTriggers(QAbstractItemView::NoEditTriggers);
    ui->listView->horizontalHeader()->setStretchLastSection(false);
    ui->listView->horizontalHeader()->setSectionResizeMode(0, QHeaderView::Stretch);
    ui->listView->horizontalHeader()->setSectionResizeMode(1, QHeaderView::ResizeToContents);
    ui->listView->horizontalHeader()->setSectionResizeMode(2, QHeaderView::ResizeToContents);
    ui->listView->horizontalHeader()->setSectionResizeMode(3, QHeaderView::ResizeToContents);
    ui->listView->verticalHeader()->setVisible(false);

    connect(ui->fileSaveButton, &QPushButton::clicked, this, &outputDataDialog::handleSaveClicked);
    connect(ui->cancelButton, &QPushButton::clicked, this, &outputDataDialog::close);
    connect(m_backend, &TrashProcessBackend::snapshotChanged, this, &outputDataDialog::refreshPreview);

    updateWindowText();
    refreshPreview();
}

// 销毁窗口时释放界面对象。
outputDataDialog::~outputDataDialog()
{
    delete ui;
}

// 切换导出类别后同步更新标题和预览表格。
void outputDataDialog::setExportCategory(outputDataDialog::ExportCategory category)
{
    if (m_category == category) {
        refreshPreview();
        return;
    }

    m_category = category;
    updateWindowText();
    refreshPreview();
}

// 读取后台最新快照并重建当前预览。
void outputDataDialog::refreshPreview()
{
    rebuildModel(currentSnapshot());
}

// 按当前勾选项导出文本或 CSV 文件。
void outputDataDialog::handleSaveClicked()
{
    const QString defaultName = defaultFileName();
    const QString initialPath = m_lastSavePath.isEmpty()
            ? QDir::home().filePath(defaultName)
            : m_lastSavePath;

    const QString selectedPath = QFileDialog::getSaveFileName(
                this,
                QStringLiteral("选择导出文件"),
                initialPath,
                QStringLiteral("Text File (*.txt);;CSV File (*.csv)"));

    if (selectedPath.isEmpty()) {
        return;
    }

    QString targetPath = selectedPath;
    if (!targetPath.endsWith(QStringLiteral(".txt"), Qt::CaseInsensitive)
            && !targetPath.endsWith(QStringLiteral(".csv"), Qt::CaseInsensitive)) {
        targetPath += QStringLiteral(".txt");
    }

    QFile file(targetPath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QMessageBox::warning(this,
                             QStringLiteral("导出失败"),
                             QStringLiteral("无法写入文件：%1").arg(targetPath));
        return;
    }

    QTextStream out(&file);
    out.setCodec("UTF-8");

    const bool isCsv = targetPath.endsWith(QStringLiteral(".csv"), Qt::CaseInsensitive);
    const QString timeText = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));
    const QString title = exportTitle();

    if (isCsv) {
        out << "导出类型,区域,监测项,当前值,单位,导出时间\n";
    } else {
        out << title << "\n";
        out << "导出时间: " << timeText << "\n";
        out << "----------------------------------------\n";
    }

    bool hasSelectedRow = false;
    QString currentArea;
    for (int row = 0; row < m_model->rowCount(); ++row) {
        QStandardItem *nameItem = m_model->item(row, 0);
        QStandardItem *checkItem = m_model->item(row, 3);
        if (!nameItem || !checkItem || !checkItem->isCheckable()) {
            continue;
        }
        if (checkItem->checkState() != Qt::Checked) {
            continue;
        }

        hasSelectedRow = true;
        const QString area = nameItem->data(AreaRole).toString();
        const QString name = nameItem->data(NameRole).toString();
        const QString value = nameItem->data(ValueRole).toString();
        const QString unit = nameItem->data(UnitRole).toString();

        if (isCsv) {
            out << '"' << title << '"' << ','
                << '"' << area << '"' << ','
                << '"' << name << '"' << ','
                << '"' << value << '"' << ','
                << '"' << unit << '"' << ','
                << '"' << timeText << '"' << '\n';
        } else {
            if (currentArea != area) {
                currentArea = area;
                out << "\n[" << currentArea << "]\n";
            }
            out << name << ": " << value;
            if (!unit.isEmpty()) {
                out << ' ' << unit;
            }
            out << '\n';
        }
    }

    file.close();

    if (!hasSelectedRow) {
        QFile::remove(targetPath);
        QMessageBox::information(this,
                                 QStringLiteral("未选择数据"),
                                 QStringLiteral("请至少勾选一条需要导出的数据。"));
        return;
    }

    m_lastSavePath = targetPath;
    QMessageBox::information(this,
                             QStringLiteral("导出成功"),
                             QStringLiteral("数据已导出到：\n%1").arg(targetPath));
    accept();
}

// 返回当前导出分类在界面上展示的标题。
QString outputDataDialog::exportTitle() const
{
    switch (m_category) {
    case KeyDataExport:
        return QStringLiteral("关键数据导出");
    case BiochemicalStageExport:
        return QStringLiteral("生化阶段数据导出");
    case NanoFiltrationExport:
        return QStringLiteral("纳滤反渗透数据导出");
    }

    return QStringLiteral("数据导出");
}

// 使用分类标题和时间戳生成默认文件名。
QString outputDataDialog::defaultFileName() const
{
    const QString timestamp = QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd_HHmmss"));
    return exportTitle() + QStringLiteral("_") + timestamp + QStringLiteral(".txt");
}

// 从后台读取当前工艺快照，便于导出和预览复用。
QVariantMap outputDataDialog::currentSnapshot() const
{
    return m_backend ? m_backend->snapshot() : QVariantMap();
}

// 对单个数值按指定小数位格式化。
QString outputDataDialog::formatValue(double value, int decimals) const
{
    return QString::number(value, 'f', decimals);
}

// 保留用户勾选状态后，按当前分类重建预览模型。
void outputDataDialog::rebuildModel(const QVariantMap &snapshot)
{
    QHash<QString, Qt::CheckState> updatedCheckStates = m_checkStates;
    for (int row = 0; row < m_model->rowCount(); ++row) {
        QStandardItem *nameItem = m_model->item(row, 0);
        QStandardItem *checkItem = m_model->item(row, 3);
        if (!nameItem || !checkItem || !checkItem->isCheckable()) {
            continue;
        }
        const QString key = nameItem->data(KeyRole).toString();
        if (!key.isEmpty()) {
            updatedCheckStates.insert(key, checkItem->checkState());
        }
    }
    m_checkStates = updatedCheckStates;

    m_model->removeRows(0, m_model->rowCount());

    switch (m_category) {
    case KeyDataExport:
        appendFields(m_model, kKeyDataFields, snapshot, &formatSnapshotValue, m_checkStates);
        break;
    case BiochemicalStageExport:
        appendFields(m_model, kBiochemicalFields, snapshot, &formatSnapshotValue, m_checkStates);
        break;
    case NanoFiltrationExport:
        appendFields(m_model, kNanoFiltrationFields, snapshot, &formatSnapshotValue, m_checkStates);
        break;
    }
}

// 让窗口标题与按钮文案跟随当前导出分类变化。
void outputDataDialog::updateWindowText()
{
    setWindowTitle(exportTitle());
    ui->fileSaveButton->setText(QStringLiteral("确认并导出..."));
    ui->cancelButton->setText(QStringLiteral("取消"));
}
