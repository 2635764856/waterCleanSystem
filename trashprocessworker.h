#ifndef TRASHPROCESSWORKER_H
#define TRASHPROCESSWORKER_H

#include <QHash>
#include <QDateTime>
#include <QObject>
#include <QSqlDatabase>
#include <QVariantMap>

class QTimer;
class ModbusRtuMaster;

// 在后台线程中维护整套污水处理流程的状态机、仿真、告警与持久化。
class TrashProcessWorker : public QObject
{
    Q_OBJECT
public:
    // 初始化工艺快照、定时器以及 Modbus 主站对象。
    explicit TrashProcessWorker(QObject *parent = nullptr);
    // 析构时释放数据库连接等后台资源。
    ~TrashProcessWorker();

public slots:
    // 启动周期性刷新并立即推送一次初始快照。
    void start();
    // 停止周期性刷新。
    void stop();
    // 关闭当前线程使用的数据库连接。
    void closeConnection();
    // 切换仿真模式开关。
    void setSimulationEnabled(bool enabled);
    // 切换指定编号水泵。
    void togglePump(int index);
    // 切换指定编号阀门。
    void toggleValve(int index);
    // 切换加热器状态。
    void toggleHeater();
    // 切换 UASB 状态。
    void toggleUasb();
    // 切换 MBR 状态。
    void toggleMbr();
    // 切换膜系统启停状态。
    void toggleFacMembrane();
    // 切换铁碳塔启停状态。
    void toggleFacTower();
    // 更新药剂液位。
    void setChemicalLevel(const QString &chemicalKey, double level);
    // 更新总电源状态并联动下游设备。
    void setTotalPower(bool on);
    // 更新生化区电源状态并联动区域设备。
    void setTrashZonePower(bool on);
    // 更新高级处理区电源状态并联动区域设备。
    void setFacZonePower(bool on);
    // 将指定告警标记为已处理。
    void processAlarm(const QString &alarmId, const QString &handlerName);
    // 合并通用外部输入数据到当前快照。
    void applyExternalData(const QVariantMap &values);
    // 合并生化区 Modbus 输入数据到当前快照。
    void applyTrashProcessModbusData(const QVariantMap &values);
    // 合并高级处理区 Modbus 输入数据到当前快照。
    void applyFacProcessModbusData(const QVariantMap &values);
    // 合并全厂概览 Modbus 输入数据到当前快照。
    void applyOverallProcessModbusData(const QVariantMap &values);
    // 主动向界面线程推送当前快照。
    void publishSnapshot();

signals:
    // 向界面线程广播最新工艺快照。
    void snapshotReady(const QVariantMap &snapshot);
    // 通知界面告警历史数据已经变化。
    void alarmHistoryChanged();

private slots:
    // 定时推进仿真、采集、告警与持久化流程。
    void tick();

private:
    // 初始化默认工艺快照与初始历史序列。
    void initializeSnapshot();
    // 将指定离散输出写回 Modbus 线圈。
    void syncDiscreteOutputToModbus(const QString &key);
    // 将全部离散输出一次性同步到 Modbus 设备。
    void syncAllDiscreteOutputsToModbus();
    // 将从 Modbus 读到的离散值合并到快照并标记是否变化。
    bool applyDiscreteOutputValue(const QString &key, bool enabled, bool *changed);
    // 从 Modbus 读取离散输出状态并刷新本地快照。
    bool refreshDiscreteOutputsFromModbus();
    // 根据布尔开关状态推导高级处理设备运行态枚举。
    void updateFacEquipmentStates();
    // 在仿真模式下推进液位、流量和工况变化。
    void updateSimulation();
    // 将一批外部输入合并到快照并补齐联动关系。
    void applySnapshotValues(const QVariantMap &values);
    // 刷新告警摘要与告警状态机。
    void refreshAlarmOutputs();
    // 重建首页告警摘要列表。
    void rebuildChartAlarmList();
    // 对关键工艺指标执行告警阈值判断。
    void evaluateAlarmStates();
    // 更新单条告警状态，并在首次触发时写入记录。
    void updateAlarmState(const QString &alarmKey,
                          bool active,
                          const QString &area,
                          const QString &content);
    // 追加一条新的告警历史记录。
    void appendAlarmRecord(const QString &alarmKey,
                           const QString &area,
                           const QString &content);
    // 按节流策略写入实时点表。
    void persistRealtimePointsIfNeeded(bool force = false);
    // 按周期写入历史点表。
    void persistHistoryPointsIfNeeded();
    // 更新或插入单个实时点。
    void upsertRealtimePoint(const QString &pointKey,
                             double value,
                             const QDateTime &collectTime);
    // 插入单个历史点。
    void insertHistoryPoint(const QString &pointKey,
                            double value,
                            const QDateTime &collectTime);
    // 向数据库写入一条新的告警记录，并返回主键。
    qlonglong insertAlarmRecordToDatabase(const QString &alarmKey,
                                          const QString &area,
                                          const QString &content);
    // 将指定告警在数据库中标记为已处理。
    void updateAlarmProcessedInDatabase(const QString &alarmId,
                                        const QString &handlerName);
    // 确保当前线程拥有可用数据库连接。
    bool ensureDatabaseConnection(QString *errorMessage);
    // 将数值约束在指定上下限内。
    double clampValue(double value, double minimum, double maximum) const;
    // 生成指定区间内的随机浮点数，用于仿真扰动。
    double randomBetween(double minimum, double maximum) const;
    // 从快照中按键读取 double 数值。
    double doubleValue(const char *key) const;
    // 从快照中按键读取 bool 数值。
    bool boolValue(const char *key) const;
    // 从快照中按键读取 int 数值。
    int intValue(const char *key) const;

private:
    QTimer *m_timer;
    QVariantMap m_snapshot;
    QHash<QString, bool> m_alarmActiveStates;
    QSqlDatabase m_database;
    QString m_connectionName;
    QDateTime m_lastRealtimePersistTime;
    QDateTime m_lastHistoryPersistTime;
    ModbusRtuMaster *m_modbusMaster;
    bool m_simulationEnabled = true;
    int m_slowHistoryTick = 0;
    int m_alarmSequence = 1000;
};

#endif // TRASHPROCESSWORKER_H
