#ifndef BUTTONSIGNAL_H
#define BUTTONSIGNAL_H

#include <QObject>

// 旧版 QML 首页使用的页面切换信号汇总器。
class buttonsignal : public QObject
{
    Q_OBJECT
public:
    // 创建信号汇总对象。
    explicit buttonsignal(QObject *parent = nullptr);
    // 触发首页数据看板切换。
    void trigerChartLine(){
        emit dataChartLine();
    }
    // 触发总流程页切换。
    void trigerWaterStepAll(){
        emit waterStepAll();
    }
    // 触发生化处理流程页切换。
    void trigerTrashStep(){
        emit trashCleanStep();
    }
    // 触发高级处理流程页切换。
    void trigerFacStep(){
        emit factoryCleanStep();
    }
    // 触发旧版首段清洗流程页切换。
    void trigerFirstCleanStep()
    {
        emit firstCleanStep();
    }
    // 触发历史趋势页切换。
    void trigerHistoryData()
    {
        emit  historyData();
    }
    // 触发告警历史页切换。
    void trigerAlarmHistory()
    {
        emit alarmHistory();
    }
    // 触发操作日志页切换。
    void trigerLogDisplay()
    {
        emit logDisplay();
    }
signals:
    // 通知切换到首页数据看板。
    void dataChartLine();
    // 通知切换到总流程页。
    void waterStepAll();
    // 通知切换到生化处理流程页。
    void trashCleanStep();
    // 通知切换到高级处理流程页。
    void factoryCleanStep();
    // 通知切换到旧版首段流程页。
    void firstCleanStep();
    // 通知切换到历史趋势页。
    void historyData();
    // 通知切换到告警历史页。
    void alarmHistory();
    // 通知切换到操作日志页。
    void logDisplay();
};

#endif // BUTTONSIGNAL_H
