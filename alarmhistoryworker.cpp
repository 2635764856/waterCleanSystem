#include "alarmhistoryworker.h"

#include <QDateTime>
#include <QSqlError>
#include <QSqlQuery>
#include <QThread>
#include <QVariant>

namespace {
// 统一把数据库返回的时间值格式化成界面可直接显示的文本。
QString formatDateTimeValue(const QVariant &value)
{
    const QDateTime dateTime = value.toDateTime();
    if (dateTime.isValid()) {
        return dateTime.toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));
    }

    return value.toString();
}
}

AlarmHistoryWorker::AlarmHistoryWorker(QObject *parent)
    : QObject(parent)
{
}

// 析构时主动回收线程私有连接，避免 Qt 跨线程数据库告警。
AlarmHistoryWorker::~AlarmHistoryWorker()
{
    closeConnection();
}

// 查询完整告警列表，并转换为 QML 易消费的字典结构。
void AlarmHistoryWorker::loadRecords()
{
    QString errorMessage;
    if (!ensureConnection(&errorMessage)) {
        emit operationFailed(errorMessage);
        emit recordsLoaded(QVariantList{});
        return;
    }

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "select alarm_id, area, content, triggered_at, is_processed, handler_name "
        "from alarm_record "
        "order by triggered_at desc, alarm_id desc"));

    if (!query.exec()) {
        emit operationFailed(query.lastError().text());
        emit recordsLoaded(QVariantList{});
        return;
    }

    QVariantList records;
    while (query.next()) {
        QVariantMap record;
        const QString handlerName = query.value(QStringLiteral("handler_name")).toString().trimmed();

        record.insert(QStringLiteral("alarmId"), query.value(QStringLiteral("alarm_id")).toString());
        record.insert(QStringLiteral("area"), query.value(QStringLiteral("area")).toString());
        record.insert(QStringLiteral("content"), query.value(QStringLiteral("content")).toString());
        record.insert(QStringLiteral("time"), formatDateTimeValue(query.value(QStringLiteral("triggered_at"))));
        record.insert(QStringLiteral("isProcessed"), query.value(QStringLiteral("is_processed")).toBool());
        record.insert(QStringLiteral("handlerName"),
                      handlerName.isEmpty() ? QStringLiteral("-") : handlerName);
        records.append(record);
    }

    emit recordsLoaded(records);
}

// 更新告警处理状态后，直接回查列表保证界面状态一致。
void AlarmHistoryWorker::processAlarm(const QString &alarmId, const QString &handlerName)
{
    QString errorMessage;
    if (!ensureConnection(&errorMessage)) {
        emit operationFailed(errorMessage);
        return;
    }

    const QString resolvedHandlerName = handlerName.trimmed().isEmpty()
            ? QStringLiteral("系统管理员")
            : handlerName.trimmed();

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "update alarm_record "
        "set is_processed = 1, handler_name = :handler_name, processed_at = :processed_at "
        "where alarm_id = :alarm_id and is_processed = 0"));
    query.bindValue(QStringLiteral(":handler_name"), resolvedHandlerName);
    query.bindValue(QStringLiteral(":processed_at"), QDateTime::currentDateTime());
    query.bindValue(QStringLiteral(":alarm_id"), alarmId);

    if (!query.exec()) {
        emit operationFailed(query.lastError().text());
        return;
    }

    loadRecords();
}

// 当前工作线程结束前显式关闭并移除独立数据库连接。
void AlarmHistoryWorker::closeConnection()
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

// 每个后台线程使用独立连接名，避免跨线程复用同一 QSqlDatabase。
bool AlarmHistoryWorker::ensureConnection(QString *errorMessage)
{
    if (m_connectionName.isEmpty()) {
        m_connectionName = QStringLiteral("alarm_history_connection_%1")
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
