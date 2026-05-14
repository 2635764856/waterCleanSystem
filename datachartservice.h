#ifndef DATACHARTSERVICE_H
#define DATACHARTSERVICE_H

#include <QObject>
#include <QString>
#include <QThread>
#include <QVariantMap>

class DataChartWorker;

// 为首页概览图表提供快照数据与加载状态。
class DataChartService : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap snapshot READ snapshot NOTIFY snapshotChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    // 初始化图表数据工作线程。
    explicit DataChartService(QObject *parent = nullptr);
    // 关闭工作线程并释放数据库资源。
    ~DataChartService();

    // 返回最近一次加载到的首页图表快照。
    QVariantMap snapshot() const;
    // 返回当前是否正在加载图表数据。
    bool loading() const;
    // 返回最近一次加载失败的原因。
    QString lastError() const;

    // 主动刷新首页概览图表数据。
    Q_INVOKABLE void refresh();

signals:
    // 通知界面快照数据已经刷新。
    void snapshotChanged();
    // 通知界面加载状态已经刷新。
    void loadingChanged();
    // 通知界面错误信息已经刷新。
    void lastErrorChanged();
    // 请求工作线程重新加载图表快照。
    void requestLoadSnapshot();

private slots:
    // 接收工作线程返回的图表快照数据。
    void handleSnapshotLoaded(const QVariantMap &snapshot);
    // 接收工作线程返回的错误信息。
    void handleOperationFailed(const QString &message);

private:
    // 统一维护加载状态并通知界面。
    void setLoading(bool loading);
    // 统一维护错误信息并通知界面。
    void setLastError(const QString &lastError);

private:
    QThread m_workerThread;
    DataChartWorker *m_worker;
    QVariantMap m_snapshot;
    bool m_loading = false;
    QString m_lastError;
};

#endif // DATACHARTSERVICE_H
