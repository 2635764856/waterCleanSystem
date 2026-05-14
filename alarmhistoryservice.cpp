#include "alarmhistoryservice.h"

#include <QDebug>
#include <QMetaObject>

#include "alarmhistoryworker.h"

// 初始化告警历史后台线程，并在创建后立即拉取一次数据。
AlarmHistoryService::AlarmHistoryService(QObject *parent)
    : QObject(parent)
    , m_worker(new AlarmHistoryWorker)
{
    m_worker->moveToThread(&m_workerThread);

    connect(&m_workerThread, &QThread::finished, m_worker, &QObject::deleteLater);
    connect(this, &AlarmHistoryService::requestLoadRecords,
            m_worker, &AlarmHistoryWorker::loadRecords, Qt::QueuedConnection);
    connect(this, &AlarmHistoryService::requestProcessAlarm,
            m_worker, &AlarmHistoryWorker::processAlarm, Qt::QueuedConnection);
    connect(m_worker, &AlarmHistoryWorker::recordsLoaded,
            this, &AlarmHistoryService::handleRecordsLoaded, Qt::QueuedConnection);
    connect(m_worker, &AlarmHistoryWorker::operationFailed,
            this, &AlarmHistoryService::handleOperationFailed, Qt::QueuedConnection);

    m_workerThread.start();
    refresh();
}

// 退出前同步关闭数据库连接并等待线程结束。
AlarmHistoryService::~AlarmHistoryService()
{
    if (m_workerThread.isRunning()) {
        QMetaObject::invokeMethod(m_worker, "closeConnection", Qt::BlockingQueuedConnection);
        m_workerThread.quit();
        m_workerThread.wait();
    }
}

// 返回当前缓存的告警记录列表。
QVariantList AlarmHistoryService::records() const
{
    return m_records;
}

// 返回是否仍处于告警历史加载流程中。
bool AlarmHistoryService::loading() const
{
    return m_loading;
}

// 返回最近一次后台错误文本。
QString AlarmHistoryService::lastError() const
{
    return m_lastError;
}

// 清空旧错误并触发后台重新查询告警历史。
void AlarmHistoryService::refresh()
{
    setLastError(QString());
    setLoading(true);
    emit requestLoadRecords();
}

// 处理指定告警前先进入加载态，便于界面显示操作反馈。
void AlarmHistoryService::processAlarm(const QString &alarmId, const QString &handlerName)
{
    if (alarmId.trimmed().isEmpty()) {
        return;
    }

    setLastError(QString());
    setLoading(true);
    emit requestProcessAlarm(alarmId, handlerName);
}

// 用后台返回的新记录替换缓存，并结束加载态。
void AlarmHistoryService::handleRecordsLoaded(const QVariantList &records)
{
    if (m_records != records) {
        m_records = records;
        emit recordsChanged();
    }

    setLoading(false);
}

// 统一记录后台错误并退出加载态。
void AlarmHistoryService::handleOperationFailed(const QString &message)
{
    qWarning() << "Alarm history database operation failed:" << message;
    setLastError(message);
    setLoading(false);
}

// 状态值真正变化时才通知界面，避免无效刷新。
void AlarmHistoryService::setLoading(bool loading)
{
    if (m_loading == loading) {
        return;
    }

    m_loading = loading;
    emit loadingChanged();
}

// 错误文本真正变化时才通知界面。
void AlarmHistoryService::setLastError(const QString &lastError)
{
    if (m_lastError == lastError) {
        return;
    }

    m_lastError = lastError;
    emit lastErrorChanged();
}
