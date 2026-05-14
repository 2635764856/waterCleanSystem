#ifndef HISTORYDATASERVICE_H
#define HISTORYDATASERVICE_H

#include <QObject>
#include <QTimer>
#include <QThread>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

class HistoryDataWorker;

// 为历史趋势页提供多条时间序列数据与刷新调度。
class HistoryDataService : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList codData READ codData NOTIFY dataChanged)
    Q_PROPERTY(QString currentCodRange READ currentCodRange NOTIFY currentCodRangeChanged)
    Q_PROPERTY(QVariantList dailyInflow READ dailyInflow NOTIFY dataChanged)
    Q_PROPERTY(QVariantList dailyOutflow READ dailyOutflow NOTIFY dataChanged)
    Q_PROPERTY(QVariantList tmp READ tmp NOTIFY dataChanged)
    Q_PROPERTY(QVariantList doData READ doData NOTIFY dataChanged)
    Q_PROPERTY(QVariantList temp READ temp NOTIFY dataChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    // 初始化历史数据工作线程与定时刷新器。
    explicit HistoryDataService(QObject *parent = nullptr);
    // 关闭工作线程并释放后台资源。
    ~HistoryDataService();

    // 返回 COD 趋势数据。
    QVariantList codData() const;
    // 返回当前 COD 图表的时间范围。
    QString currentCodRange() const;
    // 返回最近七天进水量序列。
    QVariantList dailyInflow() const;
    // 返回最近七天出水量序列。
    QVariantList dailyOutflow() const;
    // 返回 TMP 趋势数据。
    QVariantList tmp() const;
    // 返回 DO 趋势数据。
    QVariantList doData() const;
    // 返回温度趋势数据。
    QVariantList temp() const;
    // 返回当前是否正在加载历史数据。
    bool loading() const;
    // 返回最近一次加载失败的原因。
    QString lastError() const;

    // 以指定 COD 时间范围刷新整页历史图表。
    Q_INVOKABLE void refresh(const QString &codRange = QStringLiteral("24h"));
    // 仅更新当前 COD 时间范围，不立即触发查询。
    Q_INVOKABLE void setCodRange(const QString &codRange);

signals:
    // 通知界面历史序列已经整体更新。
    void dataChanged();
    // 通知界面 COD 时间范围发生变化。
    void currentCodRangeChanged();
    // 通知界面加载状态发生变化。
    void loadingChanged();
    // 通知界面错误信息发生变化。
    void lastErrorChanged();
    // 请求工作线程按指定范围加载历史序列。
    void requestLoadSeries(const QString &codRange);

private slots:
    // 接收工作线程返回的历史序列并更新缓存。
    void handleSeriesLoaded(const QString &codRange, const QVariantMap &series);
    // 接收工作线程返回的错误信息。
    void handleOperationFailed(const QString &message);

private:
    // 统一维护加载状态并通知界面。
    void setLoading(bool loading);
    // 统一维护错误信息并通知界面。
    void setLastError(const QString &lastError);
    // 将外部传入的范围规整为受支持的枚举值。
    QString normalizedCodRange(const QString &codRange) const;

private:
    QThread m_workerThread;
    HistoryDataWorker *m_worker;
    QVariantList m_codData;
    QVariantList m_dailyInflow;
    QVariantList m_dailyOutflow;
    QVariantList m_tmp;
    QVariantList m_doData;
    QVariantList m_temp;
    bool m_loading = false;
    QString m_lastError;
    QTimer *m_refreshTimer;
    QString m_currentCodRange = QStringLiteral("24h");
};

#endif // HISTORYDATASERVICE_H
