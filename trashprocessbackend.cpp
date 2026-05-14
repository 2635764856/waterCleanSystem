#include "trashprocessbackend.h"

#include <QMetaObject>

#include "operationlogservice.h"
#include "trashprocessworker.h"

// 初始化后台工艺线程、日志模型以及所有跨线程桥接信号。
TrashProcessBackend::TrashProcessBackend(QObject *parent)
    : QObject(parent)
    , m_worker(new TrashProcessWorker)
    , m_operationLogService(new OperationLogService(this))
{
    m_worker->moveToThread(&m_workerThread);

    connect(&m_workerThread, &QThread::finished, m_worker, &QObject::deleteLater);
    connect(this, &TrashProcessBackend::requestSetSimulationEnabled,
            m_worker, &TrashProcessWorker::setSimulationEnabled, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestTogglePump,
            m_worker, &TrashProcessWorker::togglePump, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestToggleValve,
            m_worker, &TrashProcessWorker::toggleValve, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestToggleHeater,
            m_worker, &TrashProcessWorker::toggleHeater, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestToggleUasb,
            m_worker, &TrashProcessWorker::toggleUasb, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestToggleMbr,
            m_worker, &TrashProcessWorker::toggleMbr, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestToggleFacMembrane,
            m_worker, &TrashProcessWorker::toggleFacMembrane, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestToggleFacTower,
            m_worker, &TrashProcessWorker::toggleFacTower, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestSetChemicalLevel,
            m_worker, &TrashProcessWorker::setChemicalLevel, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestSetTotalPower,
            m_worker, &TrashProcessWorker::setTotalPower, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestSetTrashZonePower,
            m_worker, &TrashProcessWorker::setTrashZonePower, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestSetFacZonePower,
            m_worker, &TrashProcessWorker::setFacZonePower, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestProcessAlarm,
            m_worker, &TrashProcessWorker::processAlarm, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestApplyExternalData,
            m_worker, &TrashProcessWorker::applyExternalData, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestApplyTrashProcessModbusData,
            m_worker, &TrashProcessWorker::applyTrashProcessModbusData, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestApplyFacProcessModbusData,
            m_worker, &TrashProcessWorker::applyFacProcessModbusData, Qt::QueuedConnection);
    connect(this, &TrashProcessBackend::requestApplyOverallProcessModbusData,
            m_worker, &TrashProcessWorker::applyOverallProcessModbusData, Qt::QueuedConnection);
    connect(m_worker, &TrashProcessWorker::snapshotReady,
            this, &TrashProcessBackend::handleSnapshotReady, Qt::QueuedConnection);
    connect(m_worker, &TrashProcessWorker::alarmHistoryChanged,
            this, &TrashProcessBackend::alarmHistoryChanged, Qt::QueuedConnection);

    m_workerThread.start();
    QMetaObject::invokeMethod(m_worker, "start", Qt::QueuedConnection);
}

// 析构时先关闭数据库，再停止循环，最后退出线程。
TrashProcessBackend::~TrashProcessBackend()
{
    if (m_workerThread.isRunning()) {
        QMetaObject::invokeMethod(m_worker, "closeConnection", Qt::BlockingQueuedConnection);
        QMetaObject::invokeMethod(m_worker, "stop", Qt::BlockingQueuedConnection);
        m_workerThread.quit();
        m_workerThread.wait();
    }
}

// 返回当前工艺快照缓存。
QVariantMap TrashProcessBackend::snapshot() const
{
    return m_snapshot;
}

// 返回当前仿真模式开关。
bool TrashProcessBackend::simulationEnabled() const
{
    return m_simulationEnabled;
}

// 返回供 QML 绑定的日志服务对象。
OperationLogService *TrashProcessBackend::operationLogService() const
{
    return m_operationLogService;
}

// 返回当前操作日志记录使用的操作者编号。
QString TrashProcessBackend::currentOperatorUserId() const
{
    return m_currentOperatorUserId;
}

// 将切泵请求异步转发给后台线程。
void TrashProcessBackend::togglePump(int index)
{
    emit requestTogglePump(index);
}

// 将切阀请求异步转发给后台线程。
void TrashProcessBackend::toggleValve(int index)
{
    emit requestToggleValve(index);
}

// 将加热器切换请求异步转发给后台线程。
void TrashProcessBackend::toggleHeater()
{
    emit requestToggleHeater();
}

// 将 UASB 切换请求异步转发给后台线程。
void TrashProcessBackend::toggleUasb()
{
    emit requestToggleUasb();
}

// 将 MBR 切换请求异步转发给后台线程。
void TrashProcessBackend::toggleMbr()
{
    emit requestToggleMbr();
}

// 将膜系统切换请求异步转发给后台线程。
void TrashProcessBackend::toggleFacMembrane()
{
    emit requestToggleFacMembrane();
}

// 将铁碳塔切换请求异步转发给后台线程。
void TrashProcessBackend::toggleFacTower()
{
    emit requestToggleFacTower();
}

// 把药剂液位修改请求异步转发给后台线程。
void TrashProcessBackend::setChemicalLevel(const QString &chemicalKey, double level)
{
    emit requestSetChemicalLevel(chemicalKey, level);
}

// 切换总电源时同时追加一条操作日志。
void TrashProcessBackend::setTotalPower(bool on)
{
    emit requestSetTotalPower(on);
    appendOperationLog(on ? QStringLiteral("\u5f00\u542f\u603b\u7535\u6e90")
                          : QStringLiteral("\u5173\u95ed\u603b\u7535\u6e90"));
}

// 切换生化区电源时同时追加一条操作日志。
void TrashProcessBackend::setTrashZonePower(bool on)
{
    emit requestSetTrashZonePower(on);
    appendOperationLog(on ? QStringLiteral("\u5f00\u542f\u751f\u7269-\u5316\u5b66\u5904\u7406\u533a\u7535\u6e90")
                          : QStringLiteral("\u5173\u95ed\u751f\u7269-\u5316\u5b66\u5904\u7406\u533a\u7535\u6e90"));
}

// 切换高级处理区电源时同时追加一条操作日志。
void TrashProcessBackend::setFacZonePower(bool on)
{
    emit requestSetFacZonePower(on);
    appendOperationLog(on ? QStringLiteral("\u5f00\u542f\u7eb3\u6ee4\u53cd\u6e17\u900f\u5904\u7406\u533a\u7535\u6e90")
                          : QStringLiteral("\u5173\u95ed\u7eb3\u6ee4\u53cd\u6e17\u900f\u5904\u7406\u533a\u7535\u6e90"));
}

// 将告警处理请求异步转发给后台线程。
void TrashProcessBackend::processAlarm(const QString &alarmId, const QString &handlerName)
{
    emit requestProcessAlarm(alarmId, handlerName);
}

// 将外部工艺数据异步转发给后台线程。
void TrashProcessBackend::applyExternalData(const QVariantMap &values)
{
    emit requestApplyExternalData(values);
}

// 将生化区 Modbus 数据异步转发给后台线程。
void TrashProcessBackend::applyTrashProcessModbusData(const QVariantMap &values)
{
    emit requestApplyTrashProcessModbusData(values);
}

// 将高级处理区 Modbus 数据异步转发给后台线程。
void TrashProcessBackend::applyFacProcessModbusData(const QVariantMap &values)
{
    emit requestApplyFacProcessModbusData(values);
}

// 将全厂概览 Modbus 数据异步转发给后台线程。
void TrashProcessBackend::applyOverallProcessModbusData(const QVariantMap &values)
{
    emit requestApplyOverallProcessModbusData(values);
}

// 向日志服务追加一条带当前操作者的操作记录。
void TrashProcessBackend::appendOperationLog(const QString &content)
{
    if (m_operationLogService != nullptr) {
        m_operationLogService->appendLog(content, m_currentOperatorUserId);
    }
}

// 把日志保存路径转交给日志服务维护。
void TrashProcessBackend::setLogSavePathUrl(const QUrl &savePathUrl)
{
    if (m_operationLogService != nullptr) {
        m_operationLogService->setSavePathUrl(savePathUrl);
    }
}

// 从日志服务读取当前日志文件路径。
QUrl TrashProcessBackend::logSavePathUrl() const
{
    return m_operationLogService != nullptr ? m_operationLogService->savePathUrl() : QUrl();
}

// 缓存当前操作者编号，供日志写入时复用。
void TrashProcessBackend::setCurrentOperatorUserId(const QString &userId)
{
    m_currentOperatorUserId = userId.trimmed();
}

// 仿真模式变化时同步更新本地状态并通知后台线程。
void TrashProcessBackend::setSimulationEnabled(bool enabled)
{
    if (m_simulationEnabled == enabled) {
        return;
    }

    m_simulationEnabled = enabled;
    emit simulationEnabledChanged();
    emit requestSetSimulationEnabled(enabled);
}

// 只有快照内容真正变化时才向界面发送更新。
void TrashProcessBackend::handleSnapshotReady(const QVariantMap &snapshot)
{
    if (m_snapshot == snapshot) {
        return;
    }

    m_snapshot = snapshot;
    emit snapshotChanged();
}
