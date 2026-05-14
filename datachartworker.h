#ifndef DATACHARTWORKER_H
#define DATACHARTWORKER_H

#include <QObject>
#include <QSqlDatabase>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

// 在后台线程中读取首页概览图表所需的数据库快照。
class DataChartWorker : public QObject
{
    Q_OBJECT
public:
    // 创建图表查询工作对象。
    explicit DataChartWorker(QObject *parent = nullptr);
    // 销毁前关闭线程私有数据库连接。
    ~DataChartWorker();

public slots:
    // 查询首页需要展示的实时指标与告警摘要。
    void loadSnapshot();
    // 主动关闭数据库连接。
    void closeConnection();

signals:
    // 将查询结果发送回界面线程。
    void snapshotLoaded(const QVariantMap &snapshot);
    // 将查询错误发送回界面线程。
    void operationFailed(const QString &message);

private:
    // 读取首页顶部轮播所需的未处理告警列表。
    QVariantList queryAlarmList();
    // 确保当前线程拥有可用数据库连接。
    bool ensureConnection(QString *errorMessage);

private:
    QSqlDatabase m_database;
    QString m_connectionName;
};

#endif // DATACHARTWORKER_H
