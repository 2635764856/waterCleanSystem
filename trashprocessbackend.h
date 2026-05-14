#ifndef TRASHPROCESSBACKEND_H
#define TRASHPROCESSBACKEND_H

#include <QObject>
#include <QThread>
#include <QVariantMap>
#include <QUrl>

class TrashProcessWorker;
class OperationLogService;

// 作为 QML 与后台工艺线程之间的桥接层，统一暴露快照与控制接口。
class TrashProcessBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap snapshot READ snapshot NOTIFY snapshotChanged)
    Q_PROPERTY(bool simulationEnabled READ simulationEnabled WRITE setSimulationEnabled NOTIFY simulationEnabledChanged)
    Q_PROPERTY(OperationLogService* operationLogService READ operationLogService CONSTANT)

public:
    // 初始化工艺工作线程、日志服务以及全部跨线程连接。
    explicit TrashProcessBackend(QObject *parent = nullptr);
    // 析构时安全停止工作线程并关闭数据库连接。
    ~TrashProcessBackend();

    // 返回当前工艺总快照，供 QML 直接绑定。
    QVariantMap snapshot() const;
    // 返回当前是否启用了仿真模式。
    bool simulationEnabled() const;
    // 返回操作日志模型服务。
    OperationLogService *operationLogService() const;
    // 返回当前记录日志所使用的操作员编号。
    QString currentOperatorUserId() const;

    // 切换指定编号水泵的开关状态。
    Q_INVOKABLE void togglePump(int index);
    // 切换指定编号阀门的开关状态。
    Q_INVOKABLE void toggleValve(int index);
    // 切换加热器状态。
    Q_INVOKABLE void toggleHeater();
    // 切换 UASB 设备状态。
    Q_INVOKABLE void toggleUasb();
    // 切换 MBR 设备状态。
    Q_INVOKABLE void toggleMbr();
    // 切换膜系统启停状态。
    Q_INVOKABLE void toggleFacMembrane();
    // 切换铁碳塔启停状态。
    Q_INVOKABLE void toggleFacTower();
    // 设置指定药剂液位并同步衍生指标。
    Q_INVOKABLE void setChemicalLevel(const QString &chemicalKey, double level);
    // 设置整套系统总电源状态。
    Q_INVOKABLE void setTotalPower(bool on);
    // 设置生化处理区电源状态。
    Q_INVOKABLE void setTrashZonePower(bool on);
    // 设置纳滤反渗透区电源状态。
    Q_INVOKABLE void setFacZonePower(bool on);
    // 处理指定告警并记录处理人。
    Q_INVOKABLE void processAlarm(const QString &alarmId, const QString &handlerName = QString());
    // 注入外部来源的通用工艺数据。
    Q_INVOKABLE void applyExternalData(const QVariantMap &values);
    // 注入生化处理区 Modbus 数据。
    Q_INVOKABLE void applyTrashProcessModbusData(const QVariantMap &values);
    // 注入高级处理区 Modbus 数据。
    Q_INVOKABLE void applyFacProcessModbusData(const QVariantMap &values);
    // 注入全厂概览 Modbus 数据。
    Q_INVOKABLE void applyOverallProcessModbusData(const QVariantMap &values);
    // 追加一条带当前操作者的操作日志。
    Q_INVOKABLE void appendOperationLog(const QString &content);
    // 设置操作日志文件保存位置。
    Q_INVOKABLE void setLogSavePathUrl(const QUrl &savePathUrl);
    // 返回当前操作日志文件保存位置。
    Q_INVOKABLE QUrl logSavePathUrl() const;
    // 设置当前界面操作者编号，用于日志落盘。
    Q_INVOKABLE void setCurrentOperatorUserId(const QString &userId);

public slots:
    // 切换仿真模式并通知后台线程同步。
    void setSimulationEnabled(bool enabled);

signals:
    // 通知界面整份快照已经更新。
    void snapshotChanged();
    // 通知界面告警历史需要刷新。
    void alarmHistoryChanged();
    // 通知界面仿真模式状态已经变化。
    void simulationEnabledChanged();
    // 请求后台线程切换仿真模式。
    void requestSetSimulationEnabled(bool enabled);
    // 请求后台线程切换指定水泵。
    void requestTogglePump(int index);
    // 请求后台线程切换指定阀门。
    void requestToggleValve(int index);
    // 请求后台线程切换加热器。
    void requestToggleHeater();
    // 请求后台线程切换 UASB。
    void requestToggleUasb();
    // 请求后台线程切换 MBR。
    void requestToggleMbr();
    // 请求后台线程切换膜系统。
    void requestToggleFacMembrane();
    // 请求后台线程切换铁碳塔。
    void requestToggleFacTower();
    // 请求后台线程更新药剂液位。
    void requestSetChemicalLevel(const QString &chemicalKey, double level);
    // 请求后台线程更新总电源状态。
    void requestSetTotalPower(bool on);
    // 请求后台线程更新生化区电源状态。
    void requestSetTrashZonePower(bool on);
    // 请求后台线程更新高级处理区电源状态。
    void requestSetFacZonePower(bool on);
    // 请求后台线程处理指定告警。
    void requestProcessAlarm(const QString &alarmId, const QString &handlerName);
    // 请求后台线程合并外部工艺数据。
    void requestApplyExternalData(const QVariantMap &values);
    // 请求后台线程合并生化区 Modbus 数据。
    void requestApplyTrashProcessModbusData(const QVariantMap &values);
    // 请求后台线程合并高级处理区 Modbus 数据。
    void requestApplyFacProcessModbusData(const QVariantMap &values);
    // 请求后台线程合并全厂概览 Modbus 数据。
    void requestApplyOverallProcessModbusData(const QVariantMap &values);

private slots:
    // 接收后台线程推送的新快照并更新缓存。
    void handleSnapshotReady(const QVariantMap &snapshot);

private:
    QThread m_workerThread;
    TrashProcessWorker *m_worker;
    OperationLogService *m_operationLogService;
    QVariantMap m_snapshot;
    bool m_simulationEnabled = true;
    QString m_currentOperatorUserId;
};

#endif // TRASHPROCESSBACKEND_H
