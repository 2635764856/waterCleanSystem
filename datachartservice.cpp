#include "datachartservice.h"

#include <QDebug>
#include <QMetaObject>

#include "datachartworker.h"

// 初始化首页图表后台线程。
DataChartService::DataChartService(QObject *parent)
    : QObject(parent)
    , m_worker(new DataChartWorker)
{
    m_worker->moveToThread(&m_workerThread);

    connect(&m_workerThread, &QThread::finished, m_worker, &QObject::deleteLater);
    connect(this, &DataChartService::requestLoadSnapshot,
            m_worker, &DataChartWorker::loadSnapshot, Qt::QueuedConnection);
    connect(m_worker, &DataChartWorker::snapshotLoaded,
            this, &DataChartService::handleSnapshotLoaded, Qt::QueuedConnection);
    connect(m_worker, &DataChartWorker::operationFailed,
            this, &DataChartService::handleOperationFailed, Qt::QueuedConnection);

    m_workerThread.start();
}

// 析构时同步停止后台线程并回收连接。
DataChartService::~DataChartService()
{
    if (m_workerThread.isRunning()) {
        QMetaObject::invokeMethod(m_worker, "closeConnection", Qt::BlockingQueuedConnection);
        m_workerThread.quit();
        m_workerThread.wait();
    }
}

// 返回当前缓存的首页图表快照。
QVariantMap DataChartService::snapshot() const
{
    return m_snapshot;
}

// 返回图表数据是否正在加载。
bool DataChartService::loading() const
{
    return m_loading;
}

// 返回最近一次加载错误。
QString DataChartService::lastError() const
{
    return m_lastError;
}

// 避免重复并发刷新，单次加载完成前不再发起新请求。
void DataChartService::refresh()
{
    if (m_loading) {
        return;
    }

    setLastError(QString());
    setLoading(true);
    emit requestLoadSnapshot();
}

// 用后台返回的快照替换缓存并结束加载态。
void DataChartService::handleSnapshotLoaded(const QVariantMap &snapshot)
{
    if (m_snapshot != snapshot) {
        m_snapshot = snapshot;
        emit snapshotChanged();
    }

    setLoading(false);
}

// 记录后台失败信息并结束加载态。
void DataChartService::handleOperationFailed(const QString &message)
{
    qWarning() << "Data chart database operation failed:" << message;
    setLastError(message);
    setLoading(false);
}

// 统一维护加载标记。
void DataChartService::setLoading(bool loading)
{
    if (m_loading == loading) {
        return;
    }

    m_loading = loading;
    emit loadingChanged();
}

// 统一维护错误文本。
void DataChartService::setLastError(const QString &lastError)
{
    if (m_lastError == lastError) {
        return;
    }

    m_lastError = lastError;
    emit lastErrorChanged();
}
