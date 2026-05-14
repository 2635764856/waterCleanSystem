#include "historydataworker.h"

#include <QDate>
#include <QDebug>
#include <QMap>
#include <QSqlError>
#include <QSqlQuery>
#include <QThread>
#include <QTime>
#include <QVariant>

// 创建历史数据工作对象。
HistoryDataWorker::HistoryDataWorker(QObject *parent)
    : QObject(parent)
{
}

// 析构时关闭线程私有数据库连接。
HistoryDataWorker::~HistoryDataWorker()
{
    closeConnection();
}

// 按时间范围组合查询历史趋势页需要的全部序列。
void HistoryDataWorker::loadSeries(const QString &codRange)
{
    QString errorMessage;
    if (!ensureConnection(&errorMessage)) {
        emit operationFailed(errorMessage);
        emit seriesLoaded(codRange, QVariantMap{});
        return;
    }

    const QString normalizedRange = codRange == QStringLiteral("7d")
            ? QStringLiteral("7d")
            : QStringLiteral("24h");

    const QDateTime now = QDateTime::currentDateTime();
    const QDateTime last24Hours = now.addSecs(-24 * 3600);
    const QDateTime last7Days = now.addDays(-7);
    const QDateTime last28Hours = now.addSecs(-28 * 3600);
    const QDateTime startOfSevenDayWindow(QDate::currentDate().addDays(-6), QTime(0, 0, 0));

    QVariantMap series;
    if (normalizedRange == QStringLiteral("24h")) {
        series.insert(QStringLiteral("cod"),
                      queryRecentNumericSeries(QStringLiteral("facOutflowCOD"), 12, last24Hours));
    } else {
        series.insert(QStringLiteral("cod"),
                      queryBucketedNumericSeries(QStringLiteral("facOutflowCOD"), 14, 12, last7Days));
    }

    series.insert(QStringLiteral("dailyInflow"),
                  queryDailyFlowSeries(QStringLiteral("overallInletFlow"), 7, startOfSevenDayWindow));
    series.insert(QStringLiteral("dailyOutflow"),
                  queryDailyFlowSeries(QStringLiteral("facTotalFlowRate"), 7, startOfSevenDayWindow));
    series.insert(QStringLiteral("tmp"),
                  queryRecentNumericSeries(QStringLiteral("suctionPressure"), 14, last28Hours, true));
    series.insert(QStringLiteral("do"),
                  queryRecentNumericSeries(QStringLiteral("overallBiochemDO"), 14, last28Hours));
    series.insert(QStringLiteral("temp"),
                  queryRecentNumericSeries(QStringLiteral("uasbInternalTemp"), 14, last28Hours));

    emit seriesLoaded(normalizedRange, series);
}

// 当前线程结束前关闭数据库连接。
void HistoryDataWorker::closeConnection()
{
    if (!m_connectionName.isEmpty()) {
        if (m_database.isValid() && m_database.isOpen()) {
            m_database.close();
        }
        m_database = QSqlDatabase();
        if (QSqlDatabase::contains(m_connectionName)) {
            QSqlDatabase::removeDatabase(m_connectionName);
        }
        m_connectionName.clear();
    }
}

// 查询最近若干历史点，并按时间升序返回给折线图。
QVariantList HistoryDataWorker::queryRecentNumericSeries(const QString &pointKey,
                                                         int maxPoints,
                                                         const QDateTime &fromTime,
                                                         bool absoluteValue)
{
    QVariantList values;

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "select recent.value_num "
        "from ("
        "    select ph.value_num, ph.collect_time "
        "    from point_history ph "
        "    inner join point_meta pm on pm.point_id = ph.point_id "
        "    where pm.point_key = :point_key "
        "      and ph.collect_time >= :from_time "
        "    order by ph.collect_time desc "
        "    limit %1"
        ") recent "
        "order by recent.collect_time asc").arg(maxPoints));
    query.bindValue(QStringLiteral(":point_key"), pointKey);
    query.bindValue(QStringLiteral(":from_time"), fromTime);

    if (!query.exec()) {
        qWarning() << "Failed to query recent history series for" << pointKey << ":" << query.lastError().text();
        return values;
    }

    while (query.next()) {
        double value = query.value(0).toDouble();
        if (absoluteValue && value < 0.0) {
            value = -value;
        }
        values.append(value);
    }

    return values;
}

// 将长时间窗口映射到固定数量桶位，补齐缺失桶为 0。
QVariantList HistoryDataWorker::queryBucketedNumericSeries(const QString &pointKey,
                                                           int maxPoints,
                                                           int bucketHours,
                                                           const QDateTime &fromTime,
                                                           bool absoluteValue)
{
    QVariantList values;
    QMap<qint64, double> bucketMap;

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "select ph.collect_time, ph.value_num "
        "from point_history ph "
        "inner join point_meta pm on pm.point_id = ph.point_id "
        "where pm.point_key = :point_key "
        "  and ph.collect_time >= :from_time "
        "order by ph.collect_time asc"));
    query.bindValue(QStringLiteral(":point_key"), pointKey);
    query.bindValue(QStringLiteral(":from_time"), fromTime);

    if (!query.exec()) {
        qWarning() << "Failed to query bucketed history series for" << pointKey << ":" << query.lastError().text();
        return values;
    }

    while (query.next()) {
        const QDateTime collectTime = query.value(0).toDateTime();
        double value = query.value(1).toDouble();
        if (absoluteValue && value < 0.0) {
            value = -value;
        }

        const qint64 bucketIndex = fromTime.secsTo(collectTime) / (bucketHours * 3600);
        bucketMap.insert(bucketIndex, value);
    }

    for (int index = 0; index < maxPoints; ++index) {
        values.append(bucketMap.value(index, 0.0));
    }

    return values;
}

// 按天聚合流量类数据，并换算为日累计量。
QVariantList HistoryDataWorker::queryDailyFlowSeries(const QString &pointKey,
                                                     int maxDays,
                                                     const QDateTime &fromTime)
{
    QVariantList values;
    QMap<QDate, double> valueByDate;

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "select date(ph.collect_time) as day_key, avg(ph.value_num) * 24.0 as day_value "
        "from point_history ph "
        "inner join point_meta pm on pm.point_id = ph.point_id "
        "where pm.point_key = :point_key "
        "  and ph.collect_time >= :from_time "
        "group by date(ph.collect_time) "
        "order by day_key asc"));
    query.bindValue(QStringLiteral(":point_key"), pointKey);
    query.bindValue(QStringLiteral(":from_time"), fromTime);

    if (!query.exec()) {
        qWarning() << "Failed to query daily flow series for" << pointKey << ":" << query.lastError().text();
        return values;
    }

    while (query.next()) {
        const QDate day = query.value(0).toDate();
        valueByDate.insert(day, query.value(1).toDouble());
    }

    const QDate startDate = fromTime.date();
    for (int offset = 0; offset < maxDays; ++offset) {
        const QDate day = startDate.addDays(offset);
        values.append(valueByDate.value(day, 0.0));
    }

    return values;
}

// 为当前工作线程创建或复用独立数据库连接。
bool HistoryDataWorker::ensureConnection(QString *errorMessage)
{
    if (m_connectionName.isEmpty()) {
        m_connectionName = QStringLiteral("history_data_connection_%1")
                .arg(reinterpret_cast<quintptr>(QThread::currentThreadId()));
    }

    if (m_database.isValid() && m_database.isOpen()) {
        return true;
    }

    if (QSqlDatabase::contains(m_connectionName)) {
        m_database = QSqlDatabase::database(m_connectionName);
    } else {
        m_database = QSqlDatabase::addDatabase(QStringLiteral("QODBC"), m_connectionName);
        m_database.setDatabaseName(QStringLiteral("waterCleanSystem"));
    }

    if (!m_database.open()) {
        if (errorMessage != nullptr) {
            *errorMessage = m_database.lastError().text();
        }
        return false;
    }

    QSqlQuery initQuery(m_database);
    initQuery.exec(QStringLiteral("SET NAMES 'utf8mb4'"));
    return true;
}
