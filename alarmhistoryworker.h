#ifndef ALARMHISTORYWORKER_H
#define ALARMHISTORYWORKER_H

#include <QObject>
#include <QSqlDatabase>
#include <QString>
#include <QVariantList>

// 在后台线程中执行告警历史查询与处理的数据库操作。
class AlarmHistoryWorker : public QObject
{
    Q_OBJECT
public:
    // 创建工作对象，但暂不主动建立数据库连接。
    explicit AlarmHistoryWorker(QObject *parent = nullptr);
    // 销毁前关闭独享数据库连接。
    ~AlarmHistoryWorker();

public slots:
    // 从数据库读取全部告警历史并返回给界面层。
    void loadRecords();
    // 将指定告警更新为已处理状态。
    void processAlarm(const QString &alarmId, const QString &handlerName);
    // 主动关闭当前线程私有数据库连接。
    void closeConnection();

signals:
    // 将查询到的告警记录发送回界面线程。
    void recordsLoaded(const QVariantList &records);
    // 将数据库操作失败信息发送回界面线程。
    void operationFailed(const QString &message);

private:
    // 确保当前线程拥有可用的数据库连接。
    bool ensureConnection(QString *errorMessage);

private:
    QSqlDatabase m_database;
    QString m_connectionName;
};

#endif // ALARMHISTORYWORKER_H
