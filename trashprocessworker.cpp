#include "trashprocessworker.h"

#include "modbusrtumaster.h"

#include <QDebug>
#include <QDateTime>
#include <QRandomGenerator>
#include <QSqlError>
#include <QSqlQuery>
#include <QThread>
#include <QTimer>

namespace {
// 这里集中维护仿真、告警和持久化流程使用的常量参数。
const int kRunningState = 1;
const int kSlowHistoryInterval = 6;
const int kMaxAlarmHistoryRecords = 200;
const int kRealtimePersistIntervalMs = 5000;
const double kPacChartDisplayPerLevel = 320.5 / 76.0;
const double kPamChartDisplayPerLevel = 45.2 / 63.0;
const double kCarbonChartDisplayPerLevel = 850.0 / 66.0;
const char *const kAdditionalDiscreteOutputKeys[] = {
    "heaterState",
    "uasbState",
    "mbrState",
    "facMembraneEnabled",
    "facTowerEnabled"
};

// 让模拟值按比例逐步靠近目标值，避免界面跳变过于生硬。
double smoothTowards(double current, double target, double factor)
{
    return current + (target - current) * factor;
}

// 便捷构造初始化历史序列。
QVariantList makeSeries(std::initializer_list<double> values)
{
    QVariantList series;
    for (double value : values) {
        series.append(value);
    }
    return series;
}

// 维护固定长度的历史尾部序列，用于界面实时曲线展示。
void appendHistoryPoint(QVariantMap &snapshot, const char *key, double value, int maxSize)
{
    QVariantList series = snapshot.value(QLatin1String(key)).toList();
    while (series.size() >= maxSize) {
        series.removeFirst();
    }
    series.append(value);
    snapshot.insert(QLatin1String(key), series);
}

// 在未到正式采样点之前，仅覆盖历史序列的最后一个点。
void setHistoryTail(QVariantMap &snapshot, const char *key, double value)
{
    QVariantList series = snapshot.value(QLatin1String(key)).toList();
    if (series.isEmpty()) {
        series.append(value);
    } else {
        series[series.size() - 1] = value;
    }
    snapshot.insert(QLatin1String(key), series);
}

// 统一把快照中的布尔量/状态量折叠为可写入线圈的布尔值。
bool discreteOutputValue(const QVariant &value)
{
    if (value.type() == QVariant::Bool) {
        return value.toBool();
    }

    bool ok = false;
    const int intValue = value.toInt(&ok);
    if (ok) {
        return intValue != 0;
    }

    return value.toBool();
}
}

// 初始化周期驱动定时器和 Modbus 主站，再构造默认快照。
TrashProcessWorker::TrashProcessWorker(QObject *parent)
    : QObject(parent)
    , m_timer(new QTimer(this))
    , m_modbusMaster(new ModbusRtuMaster(this))
{
    m_timer->setInterval(1000);
    connect(m_timer, &QTimer::timeout, this, &TrashProcessWorker::tick);
    initializeSnapshot();
}

// 析构时至少确保数据库连接被回收。
TrashProcessWorker::~TrashProcessWorker()
{
    closeConnection();
}

// 启动后先同步一次离散输出并推送初始快照。
void TrashProcessWorker::start()
{
    if (!m_timer->isActive()) {
        m_timer->start();
    }
    if (!m_lastHistoryPersistTime.isValid()) {
        m_lastHistoryPersistTime = QDateTime::currentDateTime();
    }
    syncAllDiscreteOutputsToModbus();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 停止后台定时刷新。
void TrashProcessWorker::stop()
{
    if (m_timer->isActive()) {
        m_timer->stop();
    }
}

// 主动释放当前线程持有的数据库连接。
void TrashProcessWorker::closeConnection()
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

// 切换仿真模式时立即把当前快照回推给界面。
void TrashProcessWorker::setSimulationEnabled(bool enabled)
{
    if (m_simulationEnabled == enabled) {
        return;
    }

    m_simulationEnabled = enabled;
    emit snapshotReady(m_snapshot);
}

// 水泵切换前会先校验所属工艺区是否处于上电状态。
void TrashProcessWorker::togglePump(int index)
{
    const bool totalPowerOn = boolValue("totalPowerOn");
    const bool trashZonePowerOn = totalPowerOn && boolValue("trashZonePowerOn");
    const bool facZonePowerOn = totalPowerOn && boolValue("facZonePowerOn");
    const bool zonePowered = index >= 1 && index <= 6 ? trashZonePowerOn : facZonePowerOn;
    if (!zonePowered) {
        return;
    }

    const QString key = QStringLiteral("pump%1Open").arg(index);
    if (!m_snapshot.contains(key)) {
        return;
    }

    m_snapshot.insert(key, !m_snapshot.value(key).toBool());
    syncDiscreteOutputToModbus(key);
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 阀门是纯离散量切换，切完后立即同步现场与告警。
void TrashProcessWorker::toggleValve(int index)
{
    const QString key = QStringLiteral("valve%1Open").arg(index);
    if (!m_snapshot.contains(key)) {
        return;
    }

    m_snapshot.insert(key, !m_snapshot.value(key).toBool());
    syncDiscreteOutputToModbus(key);
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 加热器只有在总电源和生化区电源都开启时才允许切换。
void TrashProcessWorker::toggleHeater()
{
    if (!boolValue("totalPowerOn") || !boolValue("trashZonePowerOn")) {
        return;
    }

    const int state = intValue("heaterState") == kRunningState ? 0 : kRunningState;
    m_snapshot.insert(QStringLiteral("heaterState"), state);
    syncDiscreteOutputToModbus(QStringLiteral("heaterState"));
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// UASB 的开停受生化区供电影响。
void TrashProcessWorker::toggleUasb()
{
    if (!boolValue("totalPowerOn") || !boolValue("trashZonePowerOn")) {
        return;
    }

    const int state = intValue("uasbState") == kRunningState ? 0 : kRunningState;
    m_snapshot.insert(QStringLiteral("uasbState"), state);
    syncDiscreteOutputToModbus(QStringLiteral("uasbState"));
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// MBR 的开停受生化区供电影响。
void TrashProcessWorker::toggleMbr()
{
    if (!boolValue("totalPowerOn") || !boolValue("trashZonePowerOn")) {
        return;
    }

    const int state = intValue("mbrState") == kRunningState ? 0 : kRunningState;
    m_snapshot.insert(QStringLiteral("mbrState"), state);
    syncDiscreteOutputToModbus(QStringLiteral("mbrState"));
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 高级处理膜系统开停后，还需要重算派生状态枚举。
void TrashProcessWorker::toggleFacMembrane()
{
    if (!boolValue("totalPowerOn") || !boolValue("facZonePowerOn")) {
        return;
    }

    const bool enabled = !boolValue("facMembraneEnabled");
    m_snapshot.insert(QStringLiteral("facMembraneEnabled"), enabled);
    updateFacEquipmentStates();
    syncDiscreteOutputToModbus(QStringLiteral("facMembraneEnabled"));
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 铁碳塔开停后，也会影响高级处理区设备状态展示。
void TrashProcessWorker::toggleFacTower()
{
    if (!boolValue("totalPowerOn") || !boolValue("facZonePowerOn")) {
        return;
    }

    const bool enabled = !boolValue("facTowerEnabled");
    m_snapshot.insert(QStringLiteral("facTowerEnabled"), enabled);
    updateFacEquipmentStates();
    syncDiscreteOutputToModbus(QStringLiteral("facTowerEnabled"));
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 药剂液位既影响工艺快照，也驱动首页耗材统计数值。
void TrashProcessWorker::setChemicalLevel(const QString &chemicalKey, double level)
{
    const double clampedLevel = clampValue(level, 0.0, 100.0);

    if (chemicalKey == QStringLiteral("pacLevel")) {
        m_snapshot.insert(QStringLiteral("pacLevel"), clampedLevel);
        m_snapshot.insert(QStringLiteral("chartPacUsage"), clampedLevel * kPacChartDisplayPerLevel);
    } else if (chemicalKey == QStringLiteral("pamLevel")) {
        m_snapshot.insert(QStringLiteral("pamLevel"), clampedLevel);
        m_snapshot.insert(QStringLiteral("chartPamUsage"), clampedLevel * kPamChartDisplayPerLevel);
    } else if (chemicalKey == QStringLiteral("carbonLevel")) {
        m_snapshot.insert(QStringLiteral("carbonLevel"), clampedLevel);
        m_snapshot.insert(QStringLiteral("chartCarbonUsage"), clampedLevel * kCarbonChartDisplayPerLevel);
    } else {
        return;
    }

    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 关闭总电源时，直接把全部下游离散设备复位到断电态。
void TrashProcessWorker::setTotalPower(bool on)
{
    if (boolValue("totalPowerOn") == on) {
        return;
    }

    m_snapshot.insert(QStringLiteral("totalPowerOn"), on);
    if (!on) {
        m_snapshot.insert(QStringLiteral("trashZonePowerOn"), false);
        m_snapshot.insert(QStringLiteral("facZonePowerOn"), false);
        for (int index = 1; index <= 9; ++index) {
            m_snapshot.insert(QStringLiteral("pump%1Open").arg(index), false);
        }
        m_snapshot.insert(QStringLiteral("heaterState"), 0);
        m_snapshot.insert(QStringLiteral("uasbState"), 0);
        m_snapshot.insert(QStringLiteral("mbrState"), 0);
        m_snapshot.insert(QStringLiteral("facMembraneEnabled"), false);
        m_snapshot.insert(QStringLiteral("facTowerEnabled"), false);
        m_snapshot.insert(QStringLiteral("facMembraneState"), 0);
        m_snapshot.insert(QStringLiteral("facTowerState"), 0);
    }

    syncAllDiscreteOutputsToModbus();
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 生化区电源切换会联动该区域常开设备的默认状态。
void TrashProcessWorker::setTrashZonePower(bool on)
{
    if (on && !boolValue("totalPowerOn")) {
        return;
    }
    if (boolValue("trashZonePowerOn") == on) {
        return;
    }

    m_snapshot.insert(QStringLiteral("trashZonePowerOn"), on);
    if (on) {
        m_snapshot.insert(QStringLiteral("pump1Open"), true);
        m_snapshot.insert(QStringLiteral("pump2Open"), true);
        m_snapshot.insert(QStringLiteral("pump3Open"), true);
        m_snapshot.insert(QStringLiteral("pump4Open"), true);
        m_snapshot.insert(QStringLiteral("pump5Open"), true);
        m_snapshot.insert(QStringLiteral("pump6Open"), true);
        m_snapshot.insert(QStringLiteral("heaterState"), 1);
        m_snapshot.insert(QStringLiteral("uasbState"), 1);
        m_snapshot.insert(QStringLiteral("mbrState"), 1);
    } else {
        for (int index = 1; index <= 6; ++index) {
            m_snapshot.insert(QStringLiteral("pump%1Open").arg(index), false);
        }
        m_snapshot.insert(QStringLiteral("heaterState"), 0);
        m_snapshot.insert(QStringLiteral("uasbState"), 0);
        m_snapshot.insert(QStringLiteral("mbrState"), 0);
    }

    syncAllDiscreteOutputsToModbus();
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 高级处理区电源切换同样会联动区域内泵和核心设备。
void TrashProcessWorker::setFacZonePower(bool on)
{
    if (on && !boolValue("totalPowerOn")) {
        return;
    }
    if (boolValue("facZonePowerOn") == on) {
        return;
    }

    m_snapshot.insert(QStringLiteral("facZonePowerOn"), on);
    if (on) {
        m_snapshot.insert(QStringLiteral("pump7Open"), true);
        m_snapshot.insert(QStringLiteral("pump8Open"), true);
        m_snapshot.insert(QStringLiteral("pump9Open"), true);
        m_snapshot.insert(QStringLiteral("facMembraneEnabled"), true);
        m_snapshot.insert(QStringLiteral("facTowerEnabled"), true);
    } else {
        m_snapshot.insert(QStringLiteral("pump7Open"), false);
        m_snapshot.insert(QStringLiteral("pump8Open"), false);
        m_snapshot.insert(QStringLiteral("pump9Open"), false);
        m_snapshot.insert(QStringLiteral("facMembraneEnabled"), false);
        m_snapshot.insert(QStringLiteral("facTowerEnabled"), false);
    }
    updateFacEquipmentStates();

    syncAllDiscreteOutputsToModbus();
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded(true);
    emit snapshotReady(m_snapshot);
}

// 处理告警时同时更新内存快照和数据库记录。
void TrashProcessWorker::processAlarm(const QString &alarmId, const QString &handlerName)
{
    QVariantList records = m_snapshot.value(QStringLiteral("alarmHistoryRecords")).toList();
    const QString resolvedHandlerName = handlerName.trimmed().isEmpty()
            ? QStringLiteral("系统管理员")
            : handlerName.trimmed();

    for (int index = 0; index < records.size(); ++index) {
        QVariantMap record = records.at(index).toMap();
        if (record.value(QStringLiteral("alarmId")).toString() != alarmId) {
            continue;
        }

        if (record.value(QStringLiteral("isProcessed")).toBool()
                && record.value(QStringLiteral("handlerName")).toString() == resolvedHandlerName) {
            return;
        }

        record.insert(QStringLiteral("isProcessed"), true);
        record.insert(QStringLiteral("handlerName"), resolvedHandlerName);
        records[index] = record;
        m_snapshot.insert(QStringLiteral("alarmHistoryRecords"), records);
        updateAlarmProcessedInDatabase(alarmId, resolvedHandlerName);
        emit alarmHistoryChanged();
        emit snapshotReady(m_snapshot);
        return;
    }
}

// 外部通用数据入口最终统一走快照合并逻辑。
void TrashProcessWorker::applyExternalData(const QVariantMap &values)
{
    applySnapshotValues(values);
}

// 生化区 Modbus 数据入口复用同一套合并逻辑。
void TrashProcessWorker::applyTrashProcessModbusData(const QVariantMap &values)
{
    applySnapshotValues(values);
}

// 高级处理区 Modbus 数据入口复用同一套合并逻辑。
void TrashProcessWorker::applyFacProcessModbusData(const QVariantMap &values)
{
    applySnapshotValues(values);
}

// 全厂概览 Modbus 数据入口复用同一套合并逻辑。
void TrashProcessWorker::applyOverallProcessModbusData(const QVariantMap &values)
{
    applySnapshotValues(values);
}

// 合并外部数据后，需要重新执行断电保护、衍生量重算与持久化。
void TrashProcessWorker::applySnapshotValues(const QVariantMap &values)
{
    for (QVariantMap::const_iterator it = values.constBegin(); it != values.constEnd(); ++it) {
        m_snapshot.insert(it.key(), it.value());
    }

    if (!boolValue("totalPowerOn")) {
        m_snapshot.insert(QStringLiteral("trashZonePowerOn"), false);
        m_snapshot.insert(QStringLiteral("facZonePowerOn"), false);
        for (int index = 1; index <= 9; ++index) {
            m_snapshot.insert(QStringLiteral("pump%1Open").arg(index), false);
        }
        m_snapshot.insert(QStringLiteral("heaterState"), 0);
        m_snapshot.insert(QStringLiteral("uasbState"), 0);
        m_snapshot.insert(QStringLiteral("mbrState"), 0);
        m_snapshot.insert(QStringLiteral("facMembraneEnabled"), false);
        m_snapshot.insert(QStringLiteral("facTowerEnabled"), false);
    } else {
        if (!boolValue("trashZonePowerOn")) {
            for (int index = 1; index <= 6; ++index) {
                m_snapshot.insert(QStringLiteral("pump%1Open").arg(index), false);
            }
            m_snapshot.insert(QStringLiteral("heaterState"), 0);
            m_snapshot.insert(QStringLiteral("uasbState"), 0);
            m_snapshot.insert(QStringLiteral("mbrState"), 0);
        }
        if (!boolValue("facZonePowerOn")) {
            m_snapshot.insert(QStringLiteral("pump7Open"), false);
            m_snapshot.insert(QStringLiteral("pump8Open"), false);
            m_snapshot.insert(QStringLiteral("pump9Open"), false);
            m_snapshot.insert(QStringLiteral("facMembraneEnabled"), false);
            m_snapshot.insert(QStringLiteral("facTowerEnabled"), false);
        }
    }
    updateFacEquipmentStates();

    m_snapshot.insert(QStringLiteral("chartPacUsage"),
                      clampValue(doubleValue("pacLevel") * kPacChartDisplayPerLevel, 0.0, 99999.0));
    m_snapshot.insert(QStringLiteral("chartPamUsage"),
                      clampValue(doubleValue("pamLevel") * kPamChartDisplayPerLevel, 0.0, 99999.0));
    m_snapshot.insert(QStringLiteral("chartCarbonUsage"),
                      clampValue(doubleValue("carbonLevel") * kCarbonChartDisplayPerLevel, 0.0, 99999.0));

    syncAllDiscreteOutputsToModbus();
    refreshAlarmOutputs();
    persistRealtimePointsIfNeeded();
    persistHistoryPointsIfNeeded();
    emit snapshotReady(m_snapshot);
}

// 把单个业务离散量写回现场 Modbus 线圈。
void TrashProcessWorker::syncDiscreteOutputToModbus(const QString &key)
{
    if (m_modbusMaster == nullptr) {
        return;
    }

    if (!m_snapshot.contains(key)) {
        return;
    }

    if (!m_modbusMaster->writeCoil(key, discreteOutputValue(m_snapshot.value(key)))) {
        qWarning() << "Failed to write Modbus coil for" << key << ":" << m_modbusMaster->lastError();
    }
}

// 批量把快照中的离散输出同步到现场设备。
void TrashProcessWorker::syncAllDiscreteOutputsToModbus()
{
    for (int index = 1; index <= 9; ++index) {
        syncDiscreteOutputToModbus(QStringLiteral("pump%1Open").arg(index));
    }

    for (int index = 1; index <= 15; ++index) {
        syncDiscreteOutputToModbus(QStringLiteral("valve%1Open").arg(index));
    }

    for (const char *key : kAdditionalDiscreteOutputKeys) {
        syncDiscreteOutputToModbus(QLatin1String(key));
    }
}

// 统一把读回的离散量转换成快照里的布尔或运行态枚举。
bool TrashProcessWorker::applyDiscreteOutputValue(const QString &key, bool enabled, bool *changed)
{
    if (changed != nullptr) {
        *changed = false;
    }

    if (m_modbusMaster == nullptr || !m_snapshot.contains(key)) {
        return false;
    }

    const QVariant currentValue = m_snapshot.value(key);
    const QVariant nextValue = currentValue.type() == QVariant::Bool
            ? QVariant(enabled)
            : QVariant(enabled ? kRunningState : 0);

    if (currentValue == nextValue) {
        return true;
    }

    m_snapshot.insert(key, nextValue);
    if (changed != nullptr) {
        *changed = true;
    }
    return true;
}

// 周期性从现场读取离散量，尽量让界面状态与 PLC 保持一致。
bool TrashProcessWorker::refreshDiscreteOutputsFromModbus()
{
    if (m_modbusMaster == nullptr) {
        return false;
    }

    bool snapshotChanged = false;
    QVector<bool> coilValues;

    if (m_modbusMaster->readCoils(0, 9, &coilValues)) {
        for (int index = 0; index < coilValues.size(); ++index) {
            bool changed = false;
            applyDiscreteOutputValue(QStringLiteral("pump%1Open").arg(index + 1),
                                     coilValues.at(index),
                                     &changed);
            snapshotChanged = snapshotChanged || changed;
        }
    } else {
        qWarning() << "Failed to read pump coils:" << m_modbusMaster->lastError();
    }

    if (m_modbusMaster->readCoils(100, 15, &coilValues)) {
        for (int index = 0; index < coilValues.size(); ++index) {
            bool changed = false;
            applyDiscreteOutputValue(QStringLiteral("valve%1Open").arg(index + 1),
                                     coilValues.at(index),
                                     &changed);
            snapshotChanged = snapshotChanged || changed;
        }
    } else {
        qWarning() << "Failed to read valve coils:" << m_modbusMaster->lastError();
    }

    if (m_modbusMaster->readCoils(50, 5, &coilValues)) {
        const int keyCount = sizeof(kAdditionalDiscreteOutputKeys) / sizeof(kAdditionalDiscreteOutputKeys[0]);
        const int valueCount = qMin(keyCount, coilValues.size());
        for (int index = 0; index < valueCount; ++index) {
            bool changed = false;
            applyDiscreteOutputValue(QLatin1String(kAdditionalDiscreteOutputKeys[index]),
                                     coilValues.at(index),
                                     &changed);
            snapshotChanged = snapshotChanged || changed;
        }
    } else {
        qWarning() << "Failed to read auxiliary coils:" << m_modbusMaster->lastError();
    }

    const int previousFacMembraneState = intValue("facMembraneState");
    const int previousFacTowerState = intValue("facTowerState");
    updateFacEquipmentStates();
    const bool facStateChanged = previousFacMembraneState != intValue("facMembraneState")
            || previousFacTowerState != intValue("facTowerState");

    return snapshotChanged || facStateChanged;
}

// 高级处理设备在界面中同时显示“启用态”和“运行/反洗态”。
void TrashProcessWorker::updateFacEquipmentStates()
{
    const bool facMembraneEnabled = boolValue("facMembraneEnabled");
    const bool facTowerEnabled = boolValue("facTowerEnabled");
    const bool facBackwashValveOpen = boolValue("valve13Open");

    m_snapshot.insert(QStringLiteral("facMembraneState"),
                      facMembraneEnabled ? (facBackwashValveOpen ? 2 : kRunningState) : 0);
    m_snapshot.insert(QStringLiteral("facTowerState"),
                      facTowerEnabled ? kRunningState : 0);
}

// 主动把当前完整快照推送给界面线程。
void TrashProcessWorker::publishSnapshot()
{
    emit snapshotReady(m_snapshot);
}

// 每个 tick 先拉现场离散量，再决定走纯同步还是完整仿真流程。
void TrashProcessWorker::tick()
{
    const bool discreteOutputsChanged = refreshDiscreteOutputsFromModbus();

    if (!m_simulationEnabled) {
        if (discreteOutputsChanged) {
            refreshAlarmOutputs();
            persistRealtimePointsIfNeeded(true);
            emit snapshotReady(m_snapshot);
        }
        return;
    }

    updateSimulation();
    persistRealtimePointsIfNeeded();
    persistHistoryPointsIfNeeded();
    emit snapshotReady(m_snapshot);
}

// 构造一份可直接驱动全部界面的默认工艺快照。
void TrashProcessWorker::initializeSnapshot()
{
    m_snapshot.insert(QStringLiteral("pacLevel"), 76.0);
    m_snapshot.insert(QStringLiteral("pamLevel"), 63.0);
    m_snapshot.insert(QStringLiteral("adjustTankLevel"), 48.0);
    m_snapshot.insert(QStringLiteral("coagTankLevel"), 52.0);
    m_snapshot.insert(QStringLiteral("inletPH"), 7.12);

    m_snapshot.insert(QStringLiteral("heaterOutletTemp"), 35.4);
    m_snapshot.insert(QStringLiteral("uasbInternalTemp"), 35.1);
    m_snapshot.insert(QStringLiteral("uasbPH"), 7.05);
    m_snapshot.insert(QStringLiteral("biogasFlow"), 12.8);
    m_snapshot.insert(QStringLiteral("biogasPressure"), 2.7);

    m_snapshot.insert(QStringLiteral("anoxic1_DO"), 0.35);
    m_snapshot.insert(QStringLiteral("aerobic1_DO"), 2.45);
    m_snapshot.insert(QStringLiteral("anoxic2_DO"), 0.42);
    m_snapshot.insert(QStringLiteral("aerobic2_DO"), 2.18);
    m_snapshot.insert(QStringLiteral("returnFlow"), 118.0);
    m_snapshot.insert(QStringLiteral("carbonLevel"), 66.0);

    m_snapshot.insert(QStringLiteral("mbrLevel"), 84.0);
    m_snapshot.insert(QStringLiteral("mlssValue"), 11850.0);
    m_snapshot.insert(QStringLiteral("scourAirFlow"), 152.0);
    m_snapshot.insert(QStringLiteral("scourAirPress"), 44.0);
    m_snapshot.insert(QStringLiteral("permeateFlow"), 35.4);
    m_snapshot.insert(QStringLiteral("suctionPressure"), -0.029);
    m_snapshot.insert(QStringLiteral("clearWaterLevel"), 42.0);

    m_snapshot.insert(QStringLiteral("anoxic1Level"), 12.8);
    m_snapshot.insert(QStringLiteral("aerobic1Level"), 13.6);
    m_snapshot.insert(QStringLiteral("anoxic2Level"), 11.4);
    m_snapshot.insert(QStringLiteral("aerobic2Level"), 12.2);

    m_snapshot.insert(QStringLiteral("totalPowerOn"), true);
    m_snapshot.insert(QStringLiteral("trashZonePowerOn"), true);
    m_snapshot.insert(QStringLiteral("facZonePowerOn"), true);

    m_snapshot.insert(QStringLiteral("pump1Open"), true);
    m_snapshot.insert(QStringLiteral("pump2Open"), true);
    m_snapshot.insert(QStringLiteral("pump3Open"), true);
    m_snapshot.insert(QStringLiteral("pump4Open"), true);
    m_snapshot.insert(QStringLiteral("pump5Open"), true);
    m_snapshot.insert(QStringLiteral("pump6Open"), true);
    m_snapshot.insert(QStringLiteral("pump7Open"), true);
    m_snapshot.insert(QStringLiteral("pump8Open"), true);
    m_snapshot.insert(QStringLiteral("pump9Open"), true);

    for (int i = 1; i <= 10; ++i) {
        m_snapshot.insert(QStringLiteral("valve%1Open").arg(i), true);
    }
    m_snapshot.insert(QStringLiteral("valve11Open"), true);
    m_snapshot.insert(QStringLiteral("valve12Open"), true);
    m_snapshot.insert(QStringLiteral("valve13Open"), false);
    m_snapshot.insert(QStringLiteral("valve14Open"), true);
    m_snapshot.insert(QStringLiteral("valve15Open"), true);

    m_snapshot.insert(QStringLiteral("heaterState"), 1);
    m_snapshot.insert(QStringLiteral("uasbState"), 1);
    m_snapshot.insert(QStringLiteral("mbrState"), 1);
    m_snapshot.insert(QStringLiteral("facRecycleTankLevel"), 42.0);
    m_snapshot.insert(QStringLiteral("facConcentrateTankLevel"), 68.0);
    m_snapshot.insert(QStringLiteral("facProductTankLevel"), 104.0);
    m_snapshot.insert(QStringLiteral("facFeedPrePressure"), 0.12);
    m_snapshot.insert(QStringLiteral("facFeedPostPressure"), 1.82);
    m_snapshot.insert(QStringLiteral("facFeedFlow"), 46.0);
    m_snapshot.insert(QStringLiteral("facFeedConductivity"), 1240.0);
    m_snapshot.insert(QStringLiteral("facPermeateFlow"), 33.8);
    m_snapshot.insert(QStringLiteral("facPermeateConductivity"), 42.0);
    m_snapshot.insert(QStringLiteral("facConcentrateFlow"), 11.4);
    m_snapshot.insert(QStringLiteral("facConcentratePressure"), 1.58);
    m_snapshot.insert(QStringLiteral("facHpPumpPrePressure"), 0.14);
    m_snapshot.insert(QStringLiteral("facHpPumpPostPressure"), 2.88);
    m_snapshot.insert(QStringLiteral("facTowerInletPH"), 3.6);
    m_snapshot.insert(QStringLiteral("facTowerOutletORP"), 286.0);
    m_snapshot.insert(QStringLiteral("facFilterPrePress"), 0.24);
    m_snapshot.insert(QStringLiteral("facFilterPostPress"), 0.12);
    m_snapshot.insert(QStringLiteral("facTotalFlowRate"), 35.2);
    m_snapshot.insert(QStringLiteral("facTotalFlowAcc"), 12540.0);
    m_snapshot.insert(QStringLiteral("facOutflowCOD"), 41.5);
    m_snapshot.insert(QStringLiteral("facOutflowNH3N"), 7.8);
    m_snapshot.insert(QStringLiteral("facMembraneEnabled"), true);
    m_snapshot.insert(QStringLiteral("facTowerEnabled"), true);
    m_snapshot.insert(QStringLiteral("facMembraneState"), 1);
    m_snapshot.insert(QStringLiteral("facTowerState"), 1);

    m_snapshot.insert(QStringLiteral("overallInletTankLevel"), 40.4);
    m_snapshot.insert(QStringLiteral("overallInletFlow"), 125.5);
    m_snapshot.insert(QStringLiteral("overallFilterDiff"), 45.2);
    m_snapshot.insert(QStringLiteral("overallBiochemDO"), 2.1);
    m_snapshot.insert(QStringLiteral("overallBiochemMLSS"), 3500.0);
    m_snapshot.insert(QStringLiteral("overallRoFeedPressure"), 1.85);
    m_snapshot.insert(QStringLiteral("overallOutletConductivity"), 450.0);
    m_snapshot.insert(QStringLiteral("overallInletCOD"), 2850.0);
    m_snapshot.insert(QStringLiteral("overallInletNH3N"), 820.0);
    m_snapshot.insert(QStringLiteral("overallInletTN"), 950.0);
    m_snapshot.insert(QStringLiteral("overallInletConductivity"), 15000.0);
    m_snapshot.insert(QStringLiteral("overallOutletTN"), 28.0);

    m_snapshot.insert(QStringLiteral("chartDailyInflow"), 1250.5);
    m_snapshot.insert(QStringLiteral("chartProcessedBaseWanTon"), 84.0);
    m_snapshot.insert(QStringLiteral("chartDesignCapacity"), 3200.0);
    m_snapshot.insert(QStringLiteral("chartPowerUsage"), 12540.5);
    m_snapshot.insert(QStringLiteral("chartPowerPrice"), 0.65);
    m_snapshot.insert(QStringLiteral("chartPacUsage"), 76.0 * kPacChartDisplayPerLevel);
    m_snapshot.insert(QStringLiteral("chartPamUsage"), 63.0 * kPamChartDisplayPerLevel);
    m_snapshot.insert(QStringLiteral("chartCarbonUsage"), 66.0 * kCarbonChartDisplayPerLevel);
    m_snapshot.insert(QStringLiteral("chartAlarmList"), QVariantList{});
    m_snapshot.insert(QStringLiteral("alarmHistoryRecords"), QVariantList{});

    const double initialCod = doubleValue("facOutflowCOD");
    const double initialDailyInflow = doubleValue("overallInletFlow") * 24.0;
    const double initialDailyOutflow = doubleValue("facTotalFlowRate") * 24.0;
    const double initialTmp = doubleValue("suctionPressure") < 0.0
            ? -doubleValue("suctionPressure") : doubleValue("suctionPressure");
    const double initialDo = (doubleValue("aerobic1_DO") + doubleValue("aerobic2_DO")) / 2.0;
    const double initialTemp = doubleValue("uasbInternalTemp");

    m_snapshot.insert(QStringLiteral("historyCod24h"), makeSeries({
        initialCod + 6.8, initialCod + 6.0, initialCod + 5.4, initialCod + 4.7, initialCod + 4.0,
        initialCod + 3.5, initialCod + 3.0, initialCod + 2.5, initialCod + 2.1, initialCod + 1.6,
        initialCod + 1.2, initialCod + 0.8, initialCod + 0.5, initialCod + 0.9, initialCod + 1.3,
        initialCod + 1.0, initialCod + 0.6, initialCod + 0.3, initialCod - 0.2, initialCod
    }));
    m_snapshot.insert(QStringLiteral("historyCod7d"), makeSeries({
        initialCod + 10.0, initialCod + 9.2, initialCod + 8.3, initialCod + 7.1, initialCod + 6.0,
        initialCod + 5.2, initialCod + 4.5, initialCod + 4.0, initialCod + 3.6, initialCod + 3.1,
        initialCod + 2.7, initialCod + 2.3, initialCod + 1.8, initialCod + 1.4, initialCod + 1.1,
        initialCod + 0.8, initialCod + 0.4, initialCod + 0.2, initialCod - 0.1, initialCod
    }));
    m_snapshot.insert(QStringLiteral("historyDailyInflow"), makeSeries({
        initialDailyInflow - 180.0, initialDailyInflow - 145.0, initialDailyInflow - 120.0,
        initialDailyInflow - 90.0, initialDailyInflow - 60.0, initialDailyInflow - 25.0, initialDailyInflow
    }));
    m_snapshot.insert(QStringLiteral("historyDailyOutflow"), makeSeries({
        initialDailyOutflow - 120.0, initialDailyOutflow - 95.0, initialDailyOutflow - 72.0,
        initialDailyOutflow - 55.0, initialDailyOutflow - 33.0, initialDailyOutflow - 18.0, initialDailyOutflow
    }));
    m_snapshot.insert(QStringLiteral("historyTmp"), makeSeries({
        initialTmp - 0.010, initialTmp - 0.009, initialTmp - 0.008, initialTmp - 0.007, initialTmp - 0.006,
        initialTmp - 0.005, initialTmp - 0.004, initialTmp - 0.003, initialTmp - 0.002, initialTmp - 0.001,
        initialTmp - 0.0005, initialTmp + 0.0003, initialTmp + 0.0008, initialTmp
    }));
    m_snapshot.insert(QStringLiteral("historyDo"), makeSeries({
        initialDo - 0.45, initialDo - 0.32, initialDo - 0.18, initialDo + 0.05, initialDo + 0.22,
        initialDo + 0.34, initialDo + 0.18, initialDo - 0.06, initialDo - 0.14, initialDo + 0.12,
        initialDo + 0.28, initialDo + 0.15, initialDo - 0.03, initialDo
    }));
    m_snapshot.insert(QStringLiteral("historyTemp"), makeSeries({
        initialTemp - 0.9, initialTemp - 0.7, initialTemp - 0.4, initialTemp - 0.2, initialTemp + 0.1,
        initialTemp + 0.2, initialTemp + 0.3, initialTemp - 0.1, initialTemp - 0.4, initialTemp - 0.2,
        initialTemp + 0.1, initialTemp + 0.2, initialTemp + 0.1, initialTemp
    }));

    refreshAlarmOutputs();
}

// 仿真模式通过目标值收敛和少量随机扰动来模拟过程波动。
void TrashProcessWorker::updateSimulation()
{
    const bool heaterRunning = intValue("heaterState") == kRunningState;
    const bool uasbRunning = intValue("uasbState") == kRunningState;
    const bool mbrRunning = intValue("mbrState") == kRunningState;
    const bool blowerRunning = boolValue("pump3Open");
    const bool returnPumpRunning = boolValue("pump4Open");
    const bool permeatePumpRunning = boolValue("pump5Open");
    const bool oxygenPumpRunning = boolValue("pump6Open");
    const bool facFeedPumpRunning = boolValue("pump7Open");
    const bool facHighPressurePumpRunning = boolValue("pump8Open");
    const bool facRecyclePumpRunning = boolValue("pump9Open");
    const bool adjustTankOutletOpen = boolValue("valve3Open");
    const bool overallInletOpen = boolValue("valve15Open");
    const bool overallFeedAvailable = overallInletOpen || doubleValue("overallInletTankLevel") > 12.0;
    const bool trashPermeateProducing = overallFeedAvailable && permeatePumpRunning && mbrRunning;

    const double pacDelta = boolValue("valve1Open") ? -0.35 : 0.05;
    const double pamDelta = boolValue("valve2Open") ? -0.20 : 0.04;
    const double carbonDelta = boolValue("valve7Open") ? -0.12 : 0.03;

    m_snapshot.insert(QStringLiteral("pacLevel"),
                      clampValue(doubleValue("pacLevel") + pacDelta, 0.0, 100.0));
    m_snapshot.insert(QStringLiteral("pamLevel"),
                      clampValue(doubleValue("pamLevel") + pamDelta, 0.0, 100.0));
    m_snapshot.insert(QStringLiteral("carbonLevel"),
                      clampValue(doubleValue("carbonLevel") + carbonDelta, 0.0, 100.0));

    const double adjustTankLevelTarget = overallFeedAvailable
            ? 48.0 + randomBetween(-1.0, 1.0)
            : 36.0 + randomBetween(-0.8, 0.8);
    const double adjustTankLevelNext = adjustTankOutletOpen
            ? smoothTowards(doubleValue("adjustTankLevel"), adjustTankLevelTarget, 0.18)
                + randomBetween(-0.08, 0.08)
            : doubleValue("adjustTankLevel")
                + (overallFeedAvailable ? 0.24 : 0.05)
                + randomBetween(0.0, 0.06);
    m_snapshot.insert(QStringLiteral("adjustTankLevel"),
                      clampValue(adjustTankLevelNext, 10.0, 90.0));
    m_snapshot.insert(QStringLiteral("coagTankLevel"),
                      clampValue(doubleValue("coagTankLevel")
                                 + (overallFeedAvailable ? 0.06 : -0.16)
                                 + randomBetween(-0.25, 0.25),
                                 15.0, 90.0));

    m_snapshot.insert(QStringLiteral("inletPH"),
                      clampValue(doubleValue("inletPH")
                                 + randomBetween(-0.04, 0.04),
                                 6.5, 8.4));

    const double heaterTempTarget = heaterRunning ? 35.5 : 29.0;
    const double heaterTemp = doubleValue("heaterOutletTemp");
    m_snapshot.insert(QStringLiteral("heaterOutletTemp"),
                      clampValue(heaterTemp + (heaterTempTarget - heaterTemp) * 0.25
                                 + randomBetween(-0.2, 0.2),
                                 24.0, 45.0));

    const double uasbTempTarget = heaterRunning ? 35.0 : 31.5;
    const double uasbTemp = doubleValue("uasbInternalTemp");
    m_snapshot.insert(QStringLiteral("uasbInternalTemp"),
                      clampValue(uasbTemp + (uasbTempTarget - uasbTemp) * 0.18
                                 + randomBetween(-0.12, 0.12),
                                 28.0, 40.0));

    m_snapshot.insert(QStringLiteral("uasbPH"),
                      clampValue(doubleValue("uasbPH")
                                 + randomBetween(-0.03, 0.03),
                                 6.6, 7.5));
    m_snapshot.insert(QStringLiteral("biogasFlow"),
                      clampValue(doubleValue("biogasFlow")
                                 + (uasbRunning ? 0.18 : -0.22)
                                 + randomBetween(-0.35, 0.35),
                                 2.0, 30.0));
    m_snapshot.insert(QStringLiteral("biogasPressure"),
                      clampValue(doubleValue("biogasPressure")
                                 + (uasbRunning ? 0.03 : -0.04)
                                 + randomBetween(-0.08, 0.08),
                                 0.5, 6.5));

    m_snapshot.insert(QStringLiteral("anoxic1_DO"),
                      clampValue(doubleValue("anoxic1_DO")
                                 + randomBetween(-0.05, 0.05),
                                 0.15, 0.8));
    m_snapshot.insert(QStringLiteral("anoxic2_DO"),
                      clampValue(doubleValue("anoxic2_DO")
                                 + randomBetween(-0.05, 0.05),
                                 0.15, 0.8));

    const double aerobicDelta = blowerRunning ? 0.12 : -0.18;
    m_snapshot.insert(QStringLiteral("aerobic1_DO"),
                      clampValue(doubleValue("aerobic1_DO")
                                 + aerobicDelta
                                 + randomBetween(-0.08, 0.08),
                                 0.8, 4.5));
    m_snapshot.insert(QStringLiteral("aerobic2_DO"),
                      clampValue(doubleValue("aerobic2_DO")
                                 + (oxygenPumpRunning ? 0.10 : -0.14)
                                 + randomBetween(-0.08, 0.08),
                                 0.8, 4.5));

    m_snapshot.insert(QStringLiteral("returnFlow"),
                      clampValue(doubleValue("returnFlow")
                                 + (returnPumpRunning ? 0.5 : -1.2)
                                 + randomBetween(-1.0, 1.0),
                                 60.0, 180.0));

    m_snapshot.insert(QStringLiteral("mbrLevel"),
                      clampValue(doubleValue("mbrLevel")
                                 + (trashPermeateProducing ? -0.4 : -0.08)
                                 + randomBetween(-0.3, 0.3),
                                 55.0, 96.0));
    m_snapshot.insert(QStringLiteral("mlssValue"),
                      clampValue(doubleValue("mlssValue")
                                 + randomBetween(-60.0, 60.0),
                                 8000.0, 15000.0));
    m_snapshot.insert(QStringLiteral("scourAirFlow"),
                      clampValue(doubleValue("scourAirFlow")
                                 + ((oxygenPumpRunning && mbrRunning) ? 0.9 : -1.5)
                                 + randomBetween(-2.0, 2.0),
                                 60.0, 220.0));
    m_snapshot.insert(QStringLiteral("scourAirPress"),
                      clampValue(doubleValue("scourAirPress")
                                 + randomBetween(-0.8, 0.8),
                                 20.0, 65.0));
    m_snapshot.insert(QStringLiteral("permeateFlow"),
                      clampValue(doubleValue("permeateFlow")
                                 + (trashPermeateProducing ? 0.5 : -1.2)
                                 + randomBetween(-0.6, 0.6),
                                 5.0, 60.0));

    const double tmpShift = trashPermeateProducing ? -0.0015 : 0.0012;
    m_snapshot.insert(QStringLiteral("suctionPressure"),
                      clampValue(doubleValue("suctionPressure")
                                 + tmpShift
                                 + randomBetween(-0.0015, 0.0015),
                                 -0.055, -0.005));
    const bool facMembraneEnabled = boolValue("facMembraneEnabled");
    const bool facTowerEnabled = boolValue("facTowerEnabled");
    const bool facInletOpen = boolValue("valve10Open");
    const bool facRecycleValveOpen = boolValue("valve11Open");
    const bool facConcentrateValveOpen = boolValue("valve12Open");
    const bool facBackwashValveOpen = boolValue("valve13Open");
    const bool facOutletValveOpen = boolValue("valve14Open");
    const bool facFeedActive = facMembraneEnabled
            && facInletOpen
            && facFeedPumpRunning
            && doubleValue("clearWaterLevel") > 12.0;
    const bool facTreatmentActive = facFeedActive && facHighPressurePumpRunning;
    const bool facDischargeActive = facTreatmentActive && facOutletValveOpen && facTowerEnabled;
    const bool facRecycleActive = facTreatmentActive
            && facRecyclePumpRunning
            && (facRecycleValveOpen || facConcentrateValveOpen);
    const double clearWaterLevelTarget = trashPermeateProducing
            ? 43.0 + randomBetween(-1.2, 1.2)
            : 39.0 + randomBetween(-1.0, 1.0);
    const double clearWaterLevelNext = facInletOpen
            ? smoothTowards(doubleValue("clearWaterLevel"), clearWaterLevelTarget, 0.18)
                + randomBetween(-0.10, 0.10)
            : doubleValue("clearWaterLevel")
                + (trashPermeateProducing ? 0.36 : 0.03)
                + randomBetween(0.0, 0.05);
    m_snapshot.insert(QStringLiteral("clearWaterLevel"),
                      clampValue(clearWaterLevelNext, 10.0, 98.0));

    const double overallInletTankLevelTarget = overallInletOpen
            ? 42.0 + randomBetween(-1.2, 1.2)
            : 24.0 + randomBetween(-1.0, 1.0);
    const double overallInletTankLevelNext = overallInletOpen
            ? smoothTowards(doubleValue("overallInletTankLevel"), overallInletTankLevelTarget, 0.16)
                + randomBetween(-0.08, 0.08)
            : doubleValue("overallInletTankLevel")
                - (boolValue("pump1Open") ? 0.24 : 0.12)
                + randomBetween(-0.05, 0.05);
    m_snapshot.insert(QStringLiteral("overallInletTankLevel"),
                      clampValue(overallInletTankLevelNext, 10.0, 95.0));

    m_snapshot.insert(QStringLiteral("anoxic1Level"),
                      clampValue(doubleValue("anoxic1Level")
                                 + randomBetween(-0.25, 0.25),
                                 5.0, 18.0));
    m_snapshot.insert(QStringLiteral("aerobic1Level"),
                      clampValue(doubleValue("aerobic1Level")
                                 + randomBetween(-0.25, 0.25),
                                 5.0, 18.5));
    m_snapshot.insert(QStringLiteral("anoxic2Level"),
                      clampValue(doubleValue("anoxic2Level")
                                 + randomBetween(-0.25, 0.25),
                                 5.0, 18.0));
    m_snapshot.insert(QStringLiteral("aerobic2Level"),
                      clampValue(doubleValue("aerobic2Level")
                                 + randomBetween(-0.25, 0.25),
                                 5.0, 18.5));

    m_snapshot.insert(QStringLiteral("facMembraneState"),
                      facMembraneEnabled ? (facBackwashValveOpen ? 2 : kRunningState) : 0);
    m_snapshot.insert(QStringLiteral("facTowerState"),
                      facTowerEnabled ? kRunningState : 0);

    const double facFeedPrePressureTarget = facInletOpen ? 0.12 : 0.02;
    const double facFeedPostPressureTarget = facFeedActive ? 1.82 : 0.12;
    const double facFeedFlowTarget = facFeedActive ? 45.0 + randomBetween(-4.0, 4.0) : 0.0;
    const double facFeedConductivityTarget = facInletOpen
            ? 1240.0 + randomBetween(-45.0, 45.0)
            : 980.0 + randomBetween(-20.0, 20.0);
    const double facPermeateFlowTarget = facTreatmentActive ? 33.0 + randomBetween(-3.0, 3.0) : 0.0;
    const double facPermeateConductivityTarget = facTreatmentActive
            ? 42.0 + randomBetween(-4.0, 4.0)
            : 85.0 + randomBetween(-6.0, 6.0);
    const double facConcentrateFlowTarget = facRecycleActive ? 11.0 + randomBetween(-1.2, 1.2) : 0.0;
    const double facConcentratePressureTarget = facTreatmentActive
            ? 1.58 + randomBetween(-0.08, 0.08)
            : 0.10 + randomBetween(-0.02, 0.02);
    const double facHpPumpPrePressureTarget = facFeedPumpRunning
            ? 0.14 + randomBetween(-0.02, 0.02)
            : 0.03 + randomBetween(-0.01, 0.01);
    const double facHpPumpPostPressureTarget = facHighPressurePumpRunning
            ? 2.88 + randomBetween(-0.12, 0.12)
            : 0.18 + randomBetween(-0.03, 0.03);
    const double facTowerInletPHTarget = facTreatmentActive
            ? 3.55 + randomBetween(-0.08, 0.08)
            : 4.05 + randomBetween(-0.05, 0.05);
    const double facTowerOutletORPTarget = facTreatmentActive
            ? 285.0 + randomBetween(-12.0, 12.0)
            : 210.0 + randomBetween(-10.0, 10.0);
    const double facFilterPrePressTarget = facFeedActive
            ? 0.24 + randomBetween(-0.02, 0.02)
            : 0.08 + randomBetween(-0.01, 0.01);
    const double facFilterPostPressTarget = facFeedActive
            ? 0.11 + randomBetween(-0.02, 0.02)
            : 0.04 + randomBetween(-0.01, 0.01);
    const double facTotalFlowRateTarget = facDischargeActive
            ? 35.0 + randomBetween(-2.5, 2.5)
            : 0.0;
    const double facOutflowCODTarget = facDischargeActive
            ? 41.0 + randomBetween(-3.5, 3.5)
            : 55.0 + randomBetween(-4.0, 4.0);
    const double facOutflowNH3NTarget = facDischargeActive
            ? 7.6 + randomBetween(-0.7, 0.7)
            : 10.8 + randomBetween(-0.8, 0.8);

    m_snapshot.insert(QStringLiteral("facFeedPrePressure"),
                      clampValue(smoothTowards(doubleValue("facFeedPrePressure"),
                                               facFeedPrePressureTarget, 0.30),
                                 0.0, 0.30));
    m_snapshot.insert(QStringLiteral("facFeedPostPressure"),
                      clampValue(smoothTowards(doubleValue("facFeedPostPressure"),
                                               facFeedPostPressureTarget, 0.26),
                                 0.0, 2.60));
    m_snapshot.insert(QStringLiteral("facFeedFlow"),
                      clampValue(smoothTowards(doubleValue("facFeedFlow"),
                                               facFeedFlowTarget, 0.30),
                                 0.0, 70.0));
    m_snapshot.insert(QStringLiteral("facFeedConductivity"),
                      clampValue(smoothTowards(doubleValue("facFeedConductivity"),
                                               facFeedConductivityTarget, 0.22),
                                 600.0, 1600.0));
    m_snapshot.insert(QStringLiteral("facPermeateFlow"),
                      clampValue(smoothTowards(doubleValue("facPermeateFlow"),
                                               facPermeateFlowTarget, 0.30),
                                 0.0, 55.0));
    m_snapshot.insert(QStringLiteral("facPermeateConductivity"),
                      clampValue(smoothTowards(doubleValue("facPermeateConductivity"),
                                               facPermeateConductivityTarget, 0.22),
                                 20.0, 150.0));
    m_snapshot.insert(QStringLiteral("facConcentrateFlow"),
                      clampValue(smoothTowards(doubleValue("facConcentrateFlow"),
                                               facConcentrateFlowTarget, 0.26),
                                 0.0, 25.0));
    m_snapshot.insert(QStringLiteral("facConcentratePressure"),
                      clampValue(smoothTowards(doubleValue("facConcentratePressure"),
                                               facConcentratePressureTarget, 0.24),
                                 0.0, 2.20));
    m_snapshot.insert(QStringLiteral("facHpPumpPrePressure"),
                      clampValue(smoothTowards(doubleValue("facHpPumpPrePressure"),
                                               facHpPumpPrePressureTarget, 0.30),
                                 0.0, 0.40));
    m_snapshot.insert(QStringLiteral("facHpPumpPostPressure"),
                      clampValue(smoothTowards(doubleValue("facHpPumpPostPressure"),
                                               facHpPumpPostPressureTarget, 0.24),
                                 0.0, 4.00));
    m_snapshot.insert(QStringLiteral("facTowerInletPH"),
                      clampValue(smoothTowards(doubleValue("facTowerInletPH"),
                                               facTowerInletPHTarget, 0.20),
                                 2.5, 5.0));
    m_snapshot.insert(QStringLiteral("facTowerOutletORP"),
                      clampValue(smoothTowards(doubleValue("facTowerOutletORP"),
                                               facTowerOutletORPTarget, 0.22),
                                 150.0, 400.0));
    m_snapshot.insert(QStringLiteral("facFilterPrePress"),
                      clampValue(smoothTowards(doubleValue("facFilterPrePress"),
                                               facFilterPrePressTarget, 0.28),
                                 0.0, 0.50));
    m_snapshot.insert(QStringLiteral("facFilterPostPress"),
                      clampValue(smoothTowards(doubleValue("facFilterPostPress"),
                                               facFilterPostPressTarget, 0.28),
                                 0.0, 0.40));
    m_snapshot.insert(QStringLiteral("facTotalFlowRate"),
                      clampValue(smoothTowards(doubleValue("facTotalFlowRate"),
                                               facTotalFlowRateTarget, 0.32),
                                 0.0, 60.0));
    m_snapshot.insert(QStringLiteral("facTotalFlowAcc"),
                      clampValue(doubleValue("facTotalFlowAcc")
                                 + doubleValue("facTotalFlowRate") / 3600.0,
                                 0.0, 999999.0));
    m_snapshot.insert(QStringLiteral("facOutflowCOD"),
                      clampValue(smoothTowards(doubleValue("facOutflowCOD"),
                                               facOutflowCODTarget, 0.20),
                                 20.0, 80.0));
    m_snapshot.insert(QStringLiteral("facOutflowNH3N"),
                      clampValue(smoothTowards(doubleValue("facOutflowNH3N"),
                                               facOutflowNH3NTarget, 0.20),
                                 2.0, 15.0));
    m_snapshot.insert(QStringLiteral("facRecycleTankLevel"),
                      clampValue(doubleValue("facRecycleTankLevel")
                                 + (facRecycleActive ? 0.38 : -0.05)
                                 + (facRecyclePumpRunning ? -0.26 : 0.02)
                                 + randomBetween(-0.12, 0.12),
                                 5.0, 95.0));
    m_snapshot.insert(QStringLiteral("facConcentrateTankLevel"),
                      clampValue(doubleValue("facConcentrateTankLevel")
                                 + (facFeedActive ? 0.18 : -0.04)
                                 + (facRecyclePumpRunning ? -0.20 : 0.02)
                                 + randomBetween(-0.10, 0.10),
                                 10.0, 95.0));
    const double facProductTankLevelTarget = facTreatmentActive
            ? 108.0 + randomBetween(-2.0, 2.0)
            : 102.0 + randomBetween(-1.5, 1.5);
    double facProductTankLevelNext = doubleValue("facProductTankLevel");
    if (facInletOpen && facOutletValveOpen) {
        facProductTankLevelNext = smoothTowards(facProductTankLevelNext, facProductTankLevelTarget, 0.16)
                + randomBetween(-0.12, 0.12);
    } else if (facInletOpen && !facOutletValveOpen) {
        facProductTankLevelNext = facProductTankLevelNext
                + (facTreatmentActive ? 0.30 : 0.08)
                + randomBetween(0.0, 0.06);
    } else if (!facInletOpen && facOutletValveOpen) {
        facProductTankLevelNext = facProductTankLevelNext
                - 0.26
                + randomBetween(-0.05, 0.03);
    } else {
        facProductTankLevelNext = facProductTankLevelNext
                + randomBetween(-0.03, 0.03);
    }
    m_snapshot.insert(QStringLiteral("facProductTankLevel"),
                      clampValue(facProductTankLevelNext, 25.0, 185.0));

    const double overallInletFlowTarget = overallInletOpen
            ? 125.0 + randomBetween(-8.0, 8.0)
            : 0.0;
    const double overallFilterDiffTarget = overallFeedAvailable
            ? 45.0 + randomBetween(-3.0, 3.0)
            : 8.0 + randomBetween(-1.5, 1.5);
    const double overallBiochemDOTarget
            = (doubleValue("aerobic1_DO") + doubleValue("aerobic2_DO")) / 2.0;
    const double overallBiochemMLSSTarget
            = clampValue(doubleValue("mlssValue") / 3.3 + randomBetween(-40.0, 40.0),
                         2500.0, 4500.0);
    const double overallRoFeedPressureTarget = doubleValue("facFeedPostPressure");
    const double overallOutletConductivityTarget = facDischargeActive
            ? clampValue(doubleValue("facPermeateConductivity") * 10.0 + randomBetween(-12.0, 12.0),
                         250.0, 500.0)
            : 520.0 + randomBetween(-20.0, 20.0);
    const double overallInletCODTarget = overallFeedAvailable
            ? 2850.0 + randomBetween(-140.0, 140.0)
            : 2680.0 + randomBetween(-90.0, 90.0);
    const double overallInletNH3NTarget = overallFeedAvailable
            ? 820.0 + randomBetween(-35.0, 35.0)
            : 760.0 + randomBetween(-25.0, 25.0);
    const double overallInletTNTarget = overallFeedAvailable
            ? 950.0 + randomBetween(-45.0, 45.0)
            : 900.0 + randomBetween(-35.0, 35.0);
    const double overallInletConductivityTarget = overallFeedAvailable
            ? 15000.0 + randomBetween(-350.0, 350.0)
            : 14300.0 + randomBetween(-220.0, 220.0);
    const double overallOutletTNTarget = facDischargeActive
            ? 28.0 + randomBetween(-2.8, 2.8) - (doubleValue("overallBiochemDO") > 2.0 ? 1.0 : 0.0)
            : 41.0 + randomBetween(-3.5, 3.5);

    m_snapshot.insert(QStringLiteral("overallInletFlow"),
                      clampValue(smoothTowards(doubleValue("overallInletFlow"),
                                               overallInletFlowTarget, 0.30),
                                 0.0, 180.0));
    m_snapshot.insert(QStringLiteral("overallFilterDiff"),
                      clampValue(smoothTowards(doubleValue("overallFilterDiff"),
                                               overallFilterDiffTarget, 0.28),
                                 0.0, 80.0));
    m_snapshot.insert(QStringLiteral("overallBiochemDO"),
                      clampValue(smoothTowards(doubleValue("overallBiochemDO"),
                                               overallBiochemDOTarget, 0.25),
                                 0.5, 5.0));
    m_snapshot.insert(QStringLiteral("overallBiochemMLSS"),
                      clampValue(smoothTowards(doubleValue("overallBiochemMLSS"),
                                               overallBiochemMLSSTarget, 0.18),
                                 2000.0, 5000.0));
    m_snapshot.insert(QStringLiteral("overallRoFeedPressure"),
                      clampValue(smoothTowards(doubleValue("overallRoFeedPressure"),
                                               overallRoFeedPressureTarget, 0.24),
                                 0.0, 3.0));
    m_snapshot.insert(QStringLiteral("overallOutletConductivity"),
                      clampValue(smoothTowards(doubleValue("overallOutletConductivity"),
                                               overallOutletConductivityTarget, 0.22),
                                 200.0, 650.0));
    m_snapshot.insert(QStringLiteral("overallInletCOD"),
                      clampValue(smoothTowards(doubleValue("overallInletCOD"),
                                               overallInletCODTarget, 0.18),
                                 2200.0, 3400.0));
    m_snapshot.insert(QStringLiteral("overallInletNH3N"),
                      clampValue(smoothTowards(doubleValue("overallInletNH3N"),
                                               overallInletNH3NTarget, 0.20),
                                 650.0, 980.0));
    m_snapshot.insert(QStringLiteral("overallInletTN"),
                      clampValue(smoothTowards(doubleValue("overallInletTN"),
                                               overallInletTNTarget, 0.18),
                                 760.0, 1100.0));
    m_snapshot.insert(QStringLiteral("overallInletConductivity"),
                      clampValue(smoothTowards(doubleValue("overallInletConductivity"),
                                               overallInletConductivityTarget, 0.16),
                                 12000.0, 18000.0));
    m_snapshot.insert(QStringLiteral("overallOutletTN"),
                      clampValue(smoothTowards(doubleValue("overallOutletTN"),
                                               overallOutletTNTarget, 0.18),
                                 15.0, 55.0));

    const double currentOverallInletFlow = doubleValue("overallInletFlow");
    const double currentPowerLoadKw = 18.0
            + (boolValue("pump1Open") ? 4.0 : 0.6)
            + (boolValue("pump2Open") ? 3.0 : 0.4)
            + (boolValue("pump3Open") ? 22.0 : 1.0)
            + (boolValue("pump4Open") ? 11.0 : 0.5)
            + (boolValue("pump5Open") ? 15.0 : 0.5)
            + (boolValue("pump6Open") ? 18.0 : 0.5)
            + (boolValue("pump7Open") ? 7.0 : 0.3)
            + (boolValue("pump8Open") ? 30.0 : 0.6)
            + (boolValue("pump9Open") ? 6.0 : 0.3)
            + (heaterRunning ? 26.0 : 2.0)
            + (uasbRunning ? 5.0 : 0.8);
    m_snapshot.insert(QStringLiteral("chartDailyInflow"),
                      clampValue(doubleValue("chartDailyInflow")
                                 + currentOverallInletFlow / 3600.0,
                                 0.0, 999999.0));
    m_snapshot.insert(QStringLiteral("chartPowerUsage"),
                      clampValue(doubleValue("chartPowerUsage")
                                 + currentPowerLoadKw / 3600.0,
                                 0.0, 999999.0));
    m_snapshot.insert(QStringLiteral("chartPacUsage"),
                      clampValue(doubleValue("pacLevel") * kPacChartDisplayPerLevel,
                                 0.0, 99999.0));
    m_snapshot.insert(QStringLiteral("chartPamUsage"),
                      clampValue(doubleValue("pamLevel") * kPamChartDisplayPerLevel,
                                 0.0, 99999.0));
    m_snapshot.insert(QStringLiteral("chartCarbonUsage"),
                      clampValue(doubleValue("carbonLevel") * kCarbonChartDisplayPerLevel,
                                 0.0, 99999.0));

    QVariantList chartAlarmList;
    if (!overallInletOpen) {
        chartAlarmList << QStringLiteral("总进水阀关闭，系统处于保液待流状态");
    }
    if (!facInletOpen) {
        chartAlarmList << QStringLiteral("高级处理进水阀关闭，NF/RO 段停止进水");
    }
    if (doubleValue("overallFilterDiff") > 55.0) {
        chartAlarmList << QStringLiteral("预处理过滤段压差偏高，请检查拦污负荷");
    }
    if (doubleValue("facProductTankLevel") < 45.0) {
        chartAlarmList << QStringLiteral("清水池液位偏低，建议核查后段出水调度");
    }
    if (doubleValue("facHpPumpPostPressure") > 3.20) {
        chartAlarmList << QStringLiteral("高压泵出口压力偏高，请关注膜段运行状态");
    }
    if (doubleValue("facOutflowCOD") > 50.0) {
        chartAlarmList << QStringLiteral("出水 COD 接近上限，请关注深度处理效果");
    }
    if (doubleValue("facOutflowNH3N") > 15.0) {
        chartAlarmList << QStringLiteral("出水氨氮超限风险升高，请检查生化段供氧");
    }
    if (doubleValue("overallOutletConductivity") > 520.0) {
        chartAlarmList << QStringLiteral("出水电导率偏高，请检查 NF/RO 膜分离状态");
    }
    m_snapshot.insert(QStringLiteral("chartAlarmList"), chartAlarmList);
    refreshAlarmOutputs();

    const double currentCod = doubleValue("facOutflowCOD");
    const double currentDailyInflow = currentOverallInletFlow * 24.0;
    const double currentDailyOutflow = doubleValue("facTotalFlowRate") * 24.0;
    const double currentTmp = doubleValue("suctionPressure") < 0.0
            ? -doubleValue("suctionPressure") : doubleValue("suctionPressure");
    const double currentDo = (doubleValue("aerobic1_DO") + doubleValue("aerobic2_DO")) / 2.0;
    const double currentTemp = doubleValue("uasbInternalTemp");

    appendHistoryPoint(m_snapshot, "historyCod24h", currentCod, 20);
    appendHistoryPoint(m_snapshot, "historyTmp", currentTmp, 14);
    appendHistoryPoint(m_snapshot, "historyDo", currentDo, 14);
    appendHistoryPoint(m_snapshot, "historyTemp", currentTemp, 14);

    ++m_slowHistoryTick;
    if (m_slowHistoryTick >= kSlowHistoryInterval) {
        m_slowHistoryTick = 0;
        appendHistoryPoint(m_snapshot, "historyCod7d", currentCod, 20);
        appendHistoryPoint(m_snapshot, "historyDailyInflow", currentDailyInflow, 7);
        appendHistoryPoint(m_snapshot, "historyDailyOutflow", currentDailyOutflow, 7);
    } else {
        setHistoryTail(m_snapshot, "historyCod7d", currentCod);
        setHistoryTail(m_snapshot, "historyDailyInflow", currentDailyInflow);
        setHistoryTail(m_snapshot, "historyDailyOutflow", currentDailyOutflow);
    }
}

// 简单的上下限裁剪函数，防止仿真值跑飞。
double TrashProcessWorker::clampValue(double value, double minimum, double maximum) const
{
    if (value < minimum) {
        return minimum;
    }
    if (value > maximum) {
        return maximum;
    }
    return value;
}

// 生成一个指定区间内的随机浮点数，用于制造轻微波动。
double TrashProcessWorker::randomBetween(double minimum, double maximum) const
{
    return minimum + (maximum - minimum) * QRandomGenerator::global()->generateDouble();
}

// 便捷读取快照中的浮点值。
double TrashProcessWorker::doubleValue(const char *key) const
{
    return m_snapshot.value(QLatin1String(key)).toDouble();
}

// 便捷读取快照中的布尔值。
bool TrashProcessWorker::boolValue(const char *key) const
{
    return m_snapshot.value(QLatin1String(key)).toBool();
}

// 便捷读取快照中的整型状态值。
int TrashProcessWorker::intValue(const char *key) const
{
    return m_snapshot.value(QLatin1String(key)).toInt();
}

// 统一刷新首页摘要告警和历史告警状态机。
void TrashProcessWorker::refreshAlarmOutputs()
{
    rebuildChartAlarmList();
    evaluateAlarmStates();
}

// 首页只保留最近需要关注的摘要告警文本。
void TrashProcessWorker::rebuildChartAlarmList()
{
    QVariantList chartAlarmList;

    if (!boolValue("valve15Open")) {
        chartAlarmList << QStringLiteral("总进水阀关闭，系统处于保液待流状态");
    }
    if (!boolValue("valve10Open")) {
        chartAlarmList << QStringLiteral("高级处理进水阀关闭，NF/RO 段停止进水");
    }
    if (doubleValue("overallFilterDiff") > 55.0) {
        chartAlarmList << QStringLiteral("预处理过滤段压差偏高，请检查拦污负荷");
    }
    if (doubleValue("facProductTankLevel") < 45.0) {
        chartAlarmList << QStringLiteral("清水池液位偏低，建议核查后段出水调度");
    }
    if (doubleValue("facHpPumpPostPressure") > 3.20) {
        chartAlarmList << QStringLiteral("高压泵出口压力偏高，请关注膜段运行状态");
    }
    if (doubleValue("facOutflowCOD") >= 50.0) {
        chartAlarmList << QStringLiteral("出水 COD 接近上限，请关注深度处理效果");
    }
    if (doubleValue("facOutflowNH3N") >= 15.0) {
        chartAlarmList << QStringLiteral("出水氨氮超限风险升高，请检查生化段供氧");
    }
    if (doubleValue("overallOutletConductivity") >= 520.0) {
        chartAlarmList << QStringLiteral("出水电导率偏高，请检查 NF/RO 膜分离状态");
    }

    m_snapshot.insert(QStringLiteral("chartAlarmList"), chartAlarmList);
}

// 对关键工艺指标执行阈值判断，必要时生成新的告警记录。
void TrashProcessWorker::evaluateAlarmStates()
{
    const double overallInletTankLevel = doubleValue("overallInletTankLevel");
    const double overallFilterDiff = doubleValue("overallFilterDiff");
    const double overallBiochemDO = doubleValue("overallBiochemDO");
    const double overallBiochemMLSS = doubleValue("overallBiochemMLSS");
    const double tmpValue = qAbs(doubleValue("suctionPressure"));
    const double uasbInternalTemp = doubleValue("uasbInternalTemp");
    const double facProductTankLevel = doubleValue("facProductTankLevel");
    const double facHpPumpPostPressure = doubleValue("facHpPumpPostPressure");
    const double facOutflowCOD = doubleValue("facOutflowCOD");
    const double facOutflowNH3N = doubleValue("facOutflowNH3N");
    const double overallOutletConductivity = doubleValue("overallOutletConductivity");
    const double pacLevel = doubleValue("pacLevel");
    const double pamLevel = doubleValue("pamLevel");
    const double carbonLevel = doubleValue("carbonLevel");

    updateAlarmState(QStringLiteral("overall_inlet_valve_closed"),
                     !boolValue("valve15Open"),
                     QStringLiteral("总进水段"),
                     QStringLiteral("总进水阀关闭，系统处于保液待流状态"));
    updateAlarmState(QStringLiteral("fac_inlet_valve_closed"),
                     !boolValue("valve10Open"),
                     QStringLiteral("高级处理进水"),
                     QStringLiteral("高级处理进水阀关闭，NF/RO 段停止进水"));
    updateAlarmState(QStringLiteral("overall_inlet_tank_level_unsafe"),
                     overallInletTankLevel < 15.0 || overallInletTankLevel > 92.0,
                     QStringLiteral("进水储罐"),
                     QStringLiteral("液位超出安全范围：%1 %").arg(QString::number(overallInletTankLevel, 'f', 1)));
    updateAlarmState(QStringLiteral("overall_filter_diff_high"),
                     overallFilterDiff >= 60.0,
                     QStringLiteral("预处理过滤段"),
                     QStringLiteral("过滤段压差过高：%1 kPa").arg(QString::number(overallFilterDiff, 'f', 1)));
    updateAlarmState(QStringLiteral("overall_biochem_do_unsafe"),
                     overallBiochemDO < 1.5 || overallBiochemDO > 4.0,
                     QStringLiteral("生化处理段"),
                     QStringLiteral("DO 超出安全范围：%1 mg/L").arg(QString::number(overallBiochemDO, 'f', 2)));
    updateAlarmState(QStringLiteral("overall_biochem_mlss_unsafe"),
                     overallBiochemMLSS < 2600.0 || overallBiochemMLSS > 4400.0,
                     QStringLiteral("生化处理段"),
                     QStringLiteral("MLSS 超出安全范围：%1 mg/L").arg(QString::number(overallBiochemMLSS, 'f', 0)));
    updateAlarmState(QStringLiteral("mbr_tmp_high"),
                     tmpValue >= 0.050,
                     QStringLiteral("MBR 膜池"),
                     QStringLiteral("跨膜压差 TMP 过高：%1 MPa").arg(QString::number(tmpValue, 'f', 3)));
    updateAlarmState(QStringLiteral("uasb_temp_unsafe"),
                     uasbInternalTemp < 33.5 || uasbInternalTemp > 36.8,
                     QStringLiteral("UASB 厌氧段"),
                     QStringLiteral("内部温度超出安全范围：%1 ℃").arg(QString::number(uasbInternalTemp, 'f', 1)));
    updateAlarmState(QStringLiteral("fac_product_tank_low"),
                     facProductTankLevel < 45.0,
                     QStringLiteral("清水池"),
                     QStringLiteral("液位偏低：%1 %").arg(QString::number(facProductTankLevel, 'f', 1)));
    updateAlarmState(QStringLiteral("fac_hp_pump_post_pressure_high"),
                     facHpPumpPostPressure >= 3.20,
                     QStringLiteral("高压泵"),
                     QStringLiteral("出口压力过高：%1 MPa").arg(QString::number(facHpPumpPostPressure, 'f', 2)));
    updateAlarmState(QStringLiteral("fac_outflow_cod_high"),
                     facOutflowCOD >= 50.0,
                     QStringLiteral("高级处理出水"),
                     QStringLiteral("COD 超出排放标准：%1 mg/L").arg(QString::number(facOutflowCOD, 'f', 1)));
    updateAlarmState(QStringLiteral("fac_outflow_nh3n_high"),
                     facOutflowNH3N >= 15.0,
                     QStringLiteral("高级处理出水"),
                     QStringLiteral("氨氮超出排放标准：%1 mg/L").arg(QString::number(facOutflowNH3N, 'f', 1)));
    updateAlarmState(QStringLiteral("overall_outlet_conductivity_high"),
                     overallOutletConductivity >= 520.0,
                     QStringLiteral("全场出水口"),
                     QStringLiteral("电导率偏高：%1 uS/cm").arg(QString::number(overallOutletConductivity, 'f', 0)));
    updateAlarmState(QStringLiteral("pac_level_low"),
                     pacLevel < 20.0,
                     QStringLiteral("药剂系统"),
                     QStringLiteral("PAC 储量偏低：%1 %").arg(QString::number(pacLevel, 'f', 1)));
    updateAlarmState(QStringLiteral("pam_level_low"),
                     pamLevel < 20.0,
                     QStringLiteral("药剂系统"),
                     QStringLiteral("PAM 储量偏低：%1 %").arg(QString::number(pamLevel, 'f', 1)));
    updateAlarmState(QStringLiteral("carbon_level_low"),
                     carbonLevel < 20.0,
                     QStringLiteral("药剂系统"),
                     QStringLiteral("碳源储量偏低：%1 %").arg(QString::number(carbonLevel, 'f', 1)));
}

// 告警只在从未激活变为激活时写入一条新记录，避免重复刷屏。
void TrashProcessWorker::updateAlarmState(const QString &alarmKey,
                                          bool active,
                                          const QString &area,
                                          const QString &content)
{
    const bool wasActive = m_alarmActiveStates.value(alarmKey, false);
    if (active && !wasActive) {
        appendAlarmRecord(alarmKey, area, content);
    }
    m_alarmActiveStates.insert(alarmKey, active);
}

// 告警记录同时写入数据库和内存快照，界面即可立即刷新。
void TrashProcessWorker::appendAlarmRecord(const QString &alarmKey,
                                           const QString &area,
                                           const QString &content)
{
    QVariantList records = m_snapshot.value(QStringLiteral("alarmHistoryRecords")).toList();
    const qlonglong databaseAlarmId = insertAlarmRecordToDatabase(alarmKey, area, content);
    QVariantMap record;
    record.insert(QStringLiteral("alarmId"),
                  databaseAlarmId > 0 ? QString::number(databaseAlarmId)
                                      : QString::number(m_alarmSequence++));
    record.insert(QStringLiteral("area"), area);
    record.insert(QStringLiteral("content"), content);
    record.insert(QStringLiteral("time"),
                  QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd hh:mm:ss")));
    record.insert(QStringLiteral("isProcessed"), false);
    record.insert(QStringLiteral("handlerName"), QStringLiteral("-"));

    records.prepend(record);
    while (records.size() > kMaxAlarmHistoryRecords) {
        records.removeLast();
    }

    m_snapshot.insert(QStringLiteral("alarmHistoryRecords"), records);
    emit alarmHistoryChanged();
}

// 实时点表写入频率较高，因此做毫秒级节流控制。
void TrashProcessWorker::persistRealtimePointsIfNeeded(bool force)
{
    const QDateTime now = QDateTime::currentDateTime();
    if (!force
            && m_lastRealtimePersistTime.isValid()
            && m_lastRealtimePersistTime.msecsTo(now) < kRealtimePersistIntervalMs) {
        return;
    }

    QString errorMessage;
    if (!ensureDatabaseConnection(&errorMessage)) {
        qWarning() << "Failed to connect realtime database in TrashProcessWorker:" << errorMessage;
        return;
    }

    const char *persistPointKeys[] = {
        "chartDailyInflow",
        "chartProcessedBaseWanTon",
        "chartDesignCapacity",
        "overallInletFlow",
        "facTotalFlowRate",
        "facTotalFlowAcc",
        "overallInletCOD",
        "facOutflowCOD",
        "overallInletNH3N",
        "facOutflowNH3N",
        "overallInletTN",
        "overallOutletTN",
        "overallInletConductivity",
        "overallOutletConductivity",
        "chartPacUsage",
        "chartPamUsage",
        "chartCarbonUsage",
        "chartPowerUsage",
        "chartPowerPrice"
    };

    for (const char *pointKeyChar : persistPointKeys) {
        const QString pointKey = QString::fromLatin1(pointKeyChar);
        const double value = doubleValue(pointKeyChar);
        upsertRealtimePoint(pointKey, value, now);
    }

    m_lastRealtimePersistTime = now;
}

// 历史点表按较长周期落库，避免产生过密样本。
void TrashProcessWorker::persistHistoryPointsIfNeeded()
{
    const QDateTime now = QDateTime::currentDateTime();
    if (!m_lastHistoryPersistTime.isValid()) {
        m_lastHistoryPersistTime = now;
        return;
    }

    if (m_lastHistoryPersistTime.msecsTo(now) < 2 * 60 * 60 * 1000) {
        return;
    }

    QString errorMessage;
    if (!ensureDatabaseConnection(&errorMessage)) {
        qWarning() << "Failed to connect history database in TrashProcessWorker:" << errorMessage;
        return;
    }

    const char *persistPointKeys[] = {
        "facOutflowCOD",
        "overallInletFlow",
        "facTotalFlowRate",
        "suctionPressure",
        "overallBiochemDO",
        "uasbInternalTemp"
    };

    for (const char *pointKeyChar : persistPointKeys) {
        const QString pointKey = QString::fromLatin1(pointKeyChar);
        const double value = doubleValue(pointKeyChar);
        insertHistoryPoint(pointKey, value, now);
    }

    m_lastHistoryPersistTime = now;
}

// 实时点使用 upsert，保证每个点位始终只有最新一条记录。
void TrashProcessWorker::upsertRealtimePoint(const QString &pointKey,
                                             double value,
                                             const QDateTime &collectTime)
{
    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "insert into point_realtime "
        "(point_id, value_num, value_text, value_bool, quality, collect_time, updated_at) "
        "select pm.point_id, :value_num, null, null, 'GOOD', :collect_time, :updated_at "
        "from point_meta pm "
        "where pm.point_key = :point_key "
        "on duplicate key update "
        "value_num = values(value_num), "
        "value_text = values(value_text), "
        "value_bool = values(value_bool), "
        "quality = values(quality), "
        "collect_time = values(collect_time), "
        "updated_at = values(updated_at)"));
    query.bindValue(QStringLiteral(":value_num"), value);
    query.bindValue(QStringLiteral(":collect_time"), collectTime);
    query.bindValue(QStringLiteral(":updated_at"), collectTime);
    query.bindValue(QStringLiteral(":point_key"), pointKey);

    if (!query.exec()) {
        qWarning() << "Failed to upsert realtime point for" << pointKey << ":" << query.lastError().text();
    }
}

// 历史点直接追加插入，保留时间序列轨迹。
void TrashProcessWorker::insertHistoryPoint(const QString &pointKey,
                                            double value,
                                            const QDateTime &collectTime)
{
    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "insert into point_history "
        "(point_id, value_num, value_text, value_bool, quality, collect_time, created_at) "
        "select pm.point_id, :value_num, null, null, 'GOOD', :collect_time, :created_at "
        "from point_meta pm "
        "where pm.point_key = :point_key"));
    query.bindValue(QStringLiteral(":value_num"), value);
    query.bindValue(QStringLiteral(":collect_time"), collectTime);
    query.bindValue(QStringLiteral(":created_at"), collectTime);
    query.bindValue(QStringLiteral(":point_key"), pointKey);

    if (!query.exec()) {
        qWarning() << "Failed to insert history point for" << pointKey << ":" << query.lastError().text();
    }
}

// 把新告警同步写入 alarm_record 表，并尽量返回数据库主键。
qlonglong TrashProcessWorker::insertAlarmRecordToDatabase(const QString &alarmKey,
                                                          const QString &area,
                                                          const QString &content)
{
    QString errorMessage;
    if (!ensureDatabaseConnection(&errorMessage)) {
        qWarning() << "Failed to connect alarm database in TrashProcessWorker:" << errorMessage;
        return -1;
    }

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "insert into alarm_record "
        "(alarm_key, area, content, level, triggered_at, is_processed, handler_name) "
        "values (:alarm_key, :area, :content, :level, :triggered_at, :is_processed, :handler_name)"));
    query.bindValue(QStringLiteral(":alarm_key"),
                    alarmKey.isEmpty() ? QStringLiteral("runtime_alarm") : alarmKey);
    query.bindValue(QStringLiteral(":area"), area);
    query.bindValue(QStringLiteral(":content"), content);
    query.bindValue(QStringLiteral(":level"), QStringLiteral("warning"));
    query.bindValue(QStringLiteral(":triggered_at"), QDateTime::currentDateTime());
    query.bindValue(QStringLiteral(":is_processed"), false);
    query.bindValue(QStringLiteral(":handler_name"), QStringLiteral("-"));

    if (!query.exec()) {
        qWarning() << "Failed to insert alarm record:" << query.lastError().text();
        return -1;
    }

    const QVariant insertedId = query.lastInsertId();
    if (insertedId.isValid()) {
        return insertedId.toLongLong();
    }

    return -1;
}

// 告警处理动作会回写数据库处理人和处理时间。
void TrashProcessWorker::updateAlarmProcessedInDatabase(const QString &alarmId,
                                                        const QString &handlerName)
{
    QString errorMessage;
    if (!ensureDatabaseConnection(&errorMessage)) {
        qWarning() << "Failed to connect alarm database in TrashProcessWorker:" << errorMessage;
        return;
    }

    QSqlQuery query(m_database);
    query.prepare(QStringLiteral(
        "update alarm_record "
        "set is_processed = 1, handler_name = :handler_name, processed_at = :processed_at "
        "where alarm_id = :alarm_id"));
    query.bindValue(QStringLiteral(":handler_name"), handlerName);
    query.bindValue(QStringLiteral(":processed_at"), QDateTime::currentDateTime());
    query.bindValue(QStringLiteral(":alarm_id"), alarmId);

    if (!query.exec()) {
        qWarning() << "Failed to update processed alarm record:" << query.lastError().text();
    }
}

// 该工作线程独占一个数据库连接，避免和界面线程相互干扰。
bool TrashProcessWorker::ensureDatabaseConnection(QString *errorMessage)
{
    if (m_connectionName.isEmpty()) {
        m_connectionName = QStringLiteral("trash_process_connection_%1")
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
