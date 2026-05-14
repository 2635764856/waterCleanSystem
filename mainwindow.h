#ifndef MAINWINDOW_H
#define MAINWINDOW_H

#include <QDebug>
#include <QMainWindow>
#include <QQmlContext>
#include <QQuickWidget>
#include <QString>
#include <QUrl>
#include <QFileDialog>
#include <QMessageBox>
#include <QSettings>
#include <QListView>
#include <QStandardItemModel>

#include "buttonsignal.h"
#include "devicecanvasview.h"
#include "operationlogservice.h"
#include "pumpcontrol.h"
#include "valvecontrol.h"
#include "waterlevel.h"
#include "outputdatadialog.h"

class AuthService;
class AlarmHistoryService;
class DataChartService;
class HistoryDataService;
class TrashProcessBackend;
class userInfoDialog;

QT_BEGIN_NAMESPACE
namespace Ui { class MainWindow; }
QT_END_NAMESPACE

// 主窗口负责组织传统 QWidget 界面、QML 面板与后台服务。
class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    // 初始化主界面、QML 上下文、后台服务和设备画布。
    explicit MainWindow(AuthService *authService, QWidget *parent = nullptr);
    // 释放主窗口持有的界面资源。
    ~MainWindow();
    // 设置当前登录用户编号，并同步给后台日志服务。
    void setUid(QString uid);
    // 设置当前登录用户名。
    void setUname(QString uname);
    // 返回当前登录用户编号。
    QString getUid();
    // 将中央页面切回首页。
    void goHomePage();

private slots:
    // 打开首页数据看板页面。
    void on_action1_triggered();
    // 打开总流程页面。
    void on_action_triggered();
    // 打开生化处理流程页面。
    void on_action_3_triggered();
    // 打开高级处理流程页面。
    void on_action_4_triggered();
    // 打开历史趋势页面。
    void on_action_5_triggered();
    // 打开用户信息与改密窗口。
    void on_action_2_triggered();

    // 关闭主程序窗口。
    void on_action_6_triggered();

    // 打开告警历史页面。
    void on_action_7_triggered();
    // 手动执行 PAC 补料。
    void handlePacAddClicked();
    // 手动执行 PAM 补料。
    void handlePamAddClicked();
    // 手动执行碳源补料。
    void handleCarbonAddClicked();
    // 切换到自动补料模式。
    void handleAutoModeClicked();
    // 切换到手动补料模式。
    void handleManualModeClicked();
    // 切换总电源状态。
    void handleTotalPowerClicked();
    // 切换生化区电源状态。
    void handleTrashZonePowerClicked();
    // 切换高级处理区电源状态。
    void handleFacZonePowerClicked();
    // 根据最新快照同步控制面板逻辑。
    void syncControlPanel();

    // 导出生化段报表。
    void on_action_9_triggered();

    // 导出纳滤反渗透段报表。
    void on_action_10_triggered();

    // 导出关键指标报表。
    void on_action_8_triggered();

    // 选择并保存日志文件路径。
    void on_action_12_triggered();

    // 打开操作日志页面。
    void on_action_13_triggered();

    // 保存当前系统配置到文件。
    void on_action_14_triggered();

    // 从文件加载系统配置。
    void on_action_11_triggered();

    // 打开设备布置管理页。
    void on_action_15_triggered();

signals:
    // 预留的数据看板切换信号。
    void dataChartLine();
    // 预留的导出数据触发信号。
    void outputDataClicked();
    // 预留的设备管理页切换信号。
    void toDeviceMangementPage();


private:
    // 初始化默认日志文件路径。
    void initializeLogSavePath();
    // 初始化默认配置文件路径。
    void initializeSettingSavePath();
    // 刷新按钮文本、禁用状态等控制面板外观。
    void updateControlPanelUi();
    // 将设备画布中的设备与连线保存到配置文件。
    void saveCanvasToSettings(QSettings &setting) const;
    // 从配置文件恢复设备画布中的设备与连线。
    void loadCanvasFromSettings(QSettings &setting);

    Ui::MainWindow *ui;
    AuthService *m_authService;
    AlarmHistoryService *m_alarmHistoryService;
    DataChartService *m_dataChartService;
    HistoryDataService *m_historyDataService;
    TrashProcessBackend *m_trashProcessBackend;
    userInfoDialog *ud;
    outputDataDialog *odd;
    OperationLogService *m_operationLogService;
    QString m_uid;
    QString m_uname;
    QUrl logSavePathUrl;
    QUrl settingSavePathUrl;
    bool m_autoModeEnabled = false;
    pumpControl *pc;
    valveControl *vc;
    waterLevel *wl;
    buttonsignal *bs;
    QStandardItemModel *iconListModel;
};

#endif // MAINWINDOW_H
