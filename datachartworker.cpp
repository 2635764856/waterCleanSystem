#include "datachartworker.h"

#include <QSqlError>
#include <QSqlQuery>
#include <QThread>
#include <QVariant>

// 创建首页图表查询工作对象。
DataChartWorker::DataChartWorker(QObject *parent)
    : QObject(parent)
{
}

// 析构前回收线程私有数据库连接。
DataChartWorker::~DataChartWorker()
{
    closeConnection();
}

// 一次性查询首页概览图表需要的全部实时指标。
void DataChartWorker::loadSnapshot()
{
    QString errorMessage;
    if (!ensureConnection(&errorMessage)) {
        emit operationFailed(errorMessage);
        emit snapshotLoaded(QVariantMap{});
        return;
    }

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "select pm.point_key, pr.value_num "
        "from point_realtime pr "
        "inner join point_meta pm on pm.point_id = pr.point_id "
        "where pm.point_key in ("
        "'chartDailyInflow', "
        "'chartProcessedBaseWanTon', "
        "'chartDesignCapacity', "
        "'overallInletFlow', "
        "'facTotalFlowRate', "
        "'facTotalFlowAcc', "
        "'overallInletCOD', "
        "'facOutflowCOD', "
        "'overallInletNH3N', "
        "'facOutflowNH3N', "
        "'overallInletTN', "
        "'overallOutletTN', "
        "'overallInletConductivity', "
        "'overallOutletConductivity', "
        "'chartPacUsage', "
        "'chartPamUsage', "
        "'chartCarbonUsage', "
        "'chartPowerUsage', "
        "'chartPowerPrice'"
        ")"));

    if (!query.exec()) {
        emit operationFailed(query.lastError().text());
        emit snapshotLoaded(QVariantMap{});
        return;
    }

    QVariantMap snapshot;
    while (query.next()) {
        snapshot.insert(query.value(0).toString(), query.value(1).toDouble());
    }

    snapshot.insert(QStringLiteral("chartAlarmList"), queryAlarmList());
    emit snapshotLoaded(snapshot);
}

// 当前线程结束前关闭数据库连接。
void DataChartWorker::closeConnection()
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

// 查询未处理告警摘要，供首页横幅与统计看板使用。
QVariantList DataChartWorker::queryAlarmList()
{
    QVariantList alarmList;

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "select content "
        "from alarm_record "
        "where is_processed = 0 "
        "order by triggered_at desc, alarm_id desc "
        "limit 5"));

    if (!query.exec()) {
        return alarmList;
    }

    while (query.next()) {
        const QString content = query.value(0).toString().trimmed();
        if (!content.isEmpty()) {
            alarmList.append(content);
        }
    }

    return alarmList;
}

// 以线程 id 构造独立连接名，避免多线程争用。
bool DataChartWorker::ensureConnection(QString *errorMessage)
{
    if (m_connectionName.isEmpty()) {
        m_connectionName = QStringLiteral("data_chart_connection_%1")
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
