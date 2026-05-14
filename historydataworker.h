#ifndef HISTORYDATAWORKER_H
#define HISTORYDATAWORKER_H

#include <QObject>
#include <QDateTime>
#include <QSqlDatabase>
#include <QString>
#include <QVariantMap>

// 在后台线程中执行历史曲线所需的聚合与查询逻辑。
class HistoryDataWorker : public QObject
{
    Q_OBJECT
public:
    // 创建历史数据查询工作对象。
    explicit HistoryDataWorker(QObject *parent = nullptr);
    // 销毁前释放线程私有数据库连接。
    ~HistoryDataWorker();

public slots:
    // 按指定时间范围加载历史趋势页的全部序列。
    void loadSeries(const QString &codRange);
    // 主动关闭当前线程的数据库连接。
    void closeConnection();

signals:
    // 将查询完成的历史序列发送回界面线程。
    void seriesLoaded(const QString &codRange, const QVariantMap &series);
    // 将查询失败信息发送回界面线程。
    void operationFailed(const QString &message);

private:
    // 查询最近若干个历史点，适合 24 小时趋势图。
    QVariantList queryRecentNumericSeries(const QString &pointKey,
                                          int maxPoints,
                                          const QDateTime &fromTime,
                                          bool absoluteValue = false);
    // 将较长时间窗按固定桶宽聚合后返回，适合 7 天趋势图。
    QVariantList queryBucketedNumericSeries(const QString &pointKey,
                                            int maxPoints,
                                            int bucketHours,
                                            const QDateTime &fromTime,
                                            bool absoluteValue = false);
    // 将流量类数据按天聚合，转换成日报表序列。
    QVariantList queryDailyFlowSeries(const QString &pointKey,
                                      int maxDays,
                                      const QDateTime &fromTime);
    // 确保当前线程拥有可用数据库连接。
    bool ensureConnection(QString *errorMessage);

private:
    QSqlDatabase m_database;
    QString m_connectionName;
};

#endif // HISTORYDATAWORKER_H
