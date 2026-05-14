#include "historydataservice.h"

#include <QDebug>
#include <QMetaObject>

#include "historydataworker.h"

// 初始化历史趋势后台线程，并配置两小时一次的自动刷新。
HistoryDataService::HistoryDataService(QObject *parent)
    : QObject(parent)
    , m_worker(new HistoryDataWorker)
    , m_refreshTimer(new QTimer(this))
{
    m_worker->moveToThread(&m_workerThread);

    connect(&m_workerThread, &QThread::finished, m_worker, &QObject::deleteLater);
    connect(this, &HistoryDataService::requestLoadSeries,
            m_worker, &HistoryDataWorker::loadSeries, Qt::QueuedConnection);
    connect(m_worker, &HistoryDataWorker::seriesLoaded,
            this, &HistoryDataService::handleSeriesLoaded, Qt::QueuedConnection);
    connect(m_worker, &HistoryDataWorker::operationFailed,
            this, &HistoryDataService::handleOperationFailed, Qt::QueuedConnection);
    m_refreshTimer->setInterval(2 * 60 * 60 * 1000);
    connect(m_refreshTimer, &QTimer::timeout, this, [this]() {
        refresh(m_currentCodRange);
    });

    m_workerThread.start();
}

// 析构时关闭后台线程和数据库连接。
HistoryDataService::~HistoryDataService()
{
    if (m_workerThread.isRunning()) {
        QMetaObject::invokeMethod(m_worker, "closeConnection", Qt::BlockingQueuedConnection);
        m_workerThread.quit();
        m_workerThread.wait();
    }
}

// 返回 COD 趋势数据缓存。
QVariantList HistoryDataService::codData() const
{
    return m_codData;
}

// 返回当前 COD 图的时间范围。
QString HistoryDataService::currentCodRange() const
{
    return m_currentCodRange;
}

// 返回进水量日序列缓存。
QVariantList HistoryDataService::dailyInflow() const
{
    return m_dailyInflow;
}

// 返回出水量日序列缓存。
QVariantList HistoryDataService::dailyOutflow() const
{
    return m_dailyOutflow;
}

// 返回 TMP 趋势缓存。
QVariantList HistoryDataService::tmp() const
{
    return m_tmp;
}

// 返回 DO 趋势缓存。
QVariantList HistoryDataService::doData() const
{
    return m_doData;
}

// 返回温度趋势缓存。
QVariantList HistoryDataService::temp() const
{
    return m_temp;
}

// 返回当前是否处于加载中。
bool HistoryDataService::loading() const
{
    return m_loading;
}

// 返回最近一次历史数据加载错误。
QString HistoryDataService::lastError() const
{
    return m_lastError;
}

// 刷新时会同步规范化时间范围并进入加载态。
void HistoryDataService::refresh(const QString &codRange)
{
    if (m_loading) {
        return;
    }

    const QString normalizedRange = normalizedCodRange(codRange);
    if (m_currentCodRange != normalizedRange) {
        m_currentCodRange = normalizedRange;
        emit currentCodRangeChanged();
    }

    setLastError(QString());
    setLoading(true);
    emit requestLoadSeries(m_currentCodRange);
}

// 仅修改当前时间范围，不主动触发刷新。
void HistoryDataService::setCodRange(const QString &codRange)
{
    const QString normalizedRange = normalizedCodRange(codRange);
    if (m_currentCodRange == normalizedRange) {
        return;
    }

    m_currentCodRange = normalizedRange;
    emit currentCodRangeChanged();
}

// 将后台返回的多条序列拆回各自缓存字段。
void HistoryDataService::handleSeriesLoaded(const QString &codRange, const QVariantMap &series)
{
    m_codData = series.value(QStringLiteral("cod")).toList();
    m_dailyInflow = series.value(QStringLiteral("dailyInflow")).toList();
    m_dailyOutflow = series.value(QStringLiteral("dailyOutflow")).toList();
    m_tmp = series.value(QStringLiteral("tmp")).toList();
    m_doData = series.value(QStringLiteral("do")).toList();
    m_temp = series.value(QStringLiteral("temp")).toList();

    const QString normalizedRange = normalizedCodRange(codRange);
    if (m_currentCodRange != normalizedRange) {
        m_currentCodRange = normalizedRange;
        emit currentCodRangeChanged();
    }

    emit dataChanged();
    setLoading(false);
    if (!m_refreshTimer->isActive()) {
        m_refreshTimer->start();
    }
}

// 记录后台错误并结束加载态。
void HistoryDataService::handleOperationFailed(const QString &message)
{
    qWarning() << "History data database operation failed:" << message;
    setLastError(message);
    setLoading(false);
}

// 统一维护加载状态。
void HistoryDataService::setLoading(bool loading)
{
    if (m_loading == loading) {
        return;
    }

    m_loading = loading;
    emit loadingChanged();
}

// 统一维护错误文本。
void HistoryDataService::setLastError(const QString &lastError)
{
    if (m_lastError == lastError) {
        return;
    }

    m_lastError = lastError;
    emit lastErrorChanged();
}

// 当前只支持 24h 与 7d 两种视图范围。
QString HistoryDataService::normalizedCodRange(const QString &codRange) const
{
    return codRange == QStringLiteral("7d")
            ? QStringLiteral("7d")
            : QStringLiteral("24h");
}
