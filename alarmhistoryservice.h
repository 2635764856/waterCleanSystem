#ifndef ALARMHISTORYSERVICE_H
#define ALARMHISTORYSERVICE_H

#include <QObject>
#include <QThread>
#include <QString>
#include <QVariantList>

class AlarmHistoryWorker;

// 在界面线程中封装告警历史查询与处理流程，供 QML 直接调用。
class AlarmHistoryService : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList records READ records NOTIFY recordsChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    // 初始化工作线程并建立界面层与数据库层之间的信号连接。
    explicit AlarmHistoryService(QObject *parent = nullptr);
    // 安全关闭工作线程，避免退出时遗留数据库连接。
    ~AlarmHistoryService();

    // 返回当前缓存的告警历史记录列表。
    QVariantList records() const;
    // 返回后台任务是否仍在执行。
    bool loading() const;
    // 返回最近一次后台操作失败信息。
    QString lastError() const;

    // 重新从数据库拉取完整的告警历史列表。
    Q_INVOKABLE void refresh();
    // 将指定告警标记为已处理，并记录处理人信息。
    Q_INVOKABLE void processAlarm(const QString &alarmId, const QString &handlerName = QString());

signals:
    // 告知界面记录列表已经更新。
    void recordsChanged();
    // 告知界面加载状态已经变化。
    void loadingChanged();
    // 告知界面错误信息已经变化。
    void lastErrorChanged();
    // 请求工作线程异步加载告警记录。
    void requestLoadRecords();
    // 请求工作线程异步处理指定告警。
    void requestProcessAlarm(const QString &alarmId, const QString &handlerName);

private slots:
    // 接收工作线程返回的记录列表并刷新界面缓存。
    void handleRecordsLoaded(const QVariantList &records);
    // 接收工作线程返回的错误信息并结束加载状态。
    void handleOperationFailed(const QString &message);

private:
    // 统一维护加载状态并按需发出通知。
    void setLoading(bool loading);
    // 统一维护错误文本并按需发出通知。
    void setLastError(const QString &lastError);

private:
    QThread m_workerThread;
    AlarmHistoryWorker *m_worker;
    QVariantList m_records;
    bool m_loading = false;
    QString m_lastError;
};

#endif // ALARMHISTORYSERVICE_H
