#include "modbusrtumaster.h"

#include "libmodbus.h"

#include <QByteArray>
#include <QDebug>

#include <cerrno>

namespace {
// 当前工程固定使用的串口与 RTU 通讯默认参数。
const char kPreferredPort[] = "COM6";
const int kDefaultBaudRate = 9600;
const char kDefaultParity = 'N';
const int kDefaultDataBits = 8;
const int kDefaultStopBits = 1;
const int kUnifiedBusSlaveId = 1;
const int kResponseTimeoutSec = 1;
const int kResponseTimeoutUsec = 0;
const int kByteTimeoutSec = 0;
const int kByteTimeoutUsec = 500000;
}

// 初始化主站对象并建立业务键与线圈地址的映射表。
ModbusRtuMaster::ModbusRtuMaster(QObject *parent)
    : QObject(parent)
    , m_context(nullptr)
    , m_portName(QString::fromLatin1(kPreferredPort))
    , m_currentSlaveId(-1)
{
    initializeCoilMap();
}

// 释放串口上下文，确保程序退出时正确关闭串口。
ModbusRtuMaster::~ModbusRtuMaster()
{
    closeContext();
}

// 按业务键名写线圈，屏蔽上层对从站号和线圈地址的感知。
bool ModbusRtuMaster::writeCoil(const QString &deviceKey, bool enabled)
{
    const QHash<QString, CoilTarget>::const_iterator it = m_coilMap.constFind(deviceKey);
    if (it == m_coilMap.constEnd()) {
        m_lastError = QStringLiteral("Unknown device key: %1").arg(deviceKey);
        return false;
    }

    if (!ensureConnected(it->slaveId)) {
        return false;
    }

    if (modbus_write_bit(m_context, it->coilAddress, enabled ? 1 : 0) == -1) {
        m_lastError = resolveErrorText(QStringLiteral("Failed to write coil for %1").arg(deviceKey));
        closeContext();
        return false;
    }

    if (modbus_flush(m_context) == -1) {
        qWarning() << "Modbus flush failed for" << deviceKey << ":" << resolveErrorText(QString());
    }

    m_lastError.clear();
    return true;
}

// 读取单个线圈状态，用于把现场设备状态回灌到快照。
bool ModbusRtuMaster::readCoil(const QString &deviceKey, bool *enabled)
{
    if (enabled == nullptr) {
        m_lastError = QStringLiteral("Output pointer is null for %1").arg(deviceKey);
        return false;
    }

    const QHash<QString, CoilTarget>::const_iterator it = m_coilMap.constFind(deviceKey);
    if (it == m_coilMap.constEnd()) {
        m_lastError = QStringLiteral("Unknown device key: %1").arg(deviceKey);
        return false;
    }

    if (!ensureConnected(it->slaveId)) {
        return false;
    }

    uint8_t coilValue = 0;
    if (modbus_read_bits(m_context, it->coilAddress, 1, &coilValue) == -1) {
        m_lastError = resolveErrorText(QStringLiteral("Failed to read coil for %1").arg(deviceKey));
        closeContext();
        return false;
    }

    *enabled = coilValue != 0;
    m_lastError.clear();
    return true;
}

// 批量读取一段线圈，减少频繁逐点读取带来的通讯开销。
bool ModbusRtuMaster::readCoils(int startAddress, int count, QVector<bool> *values, int slaveId)
{
    if (values == nullptr) {
        m_lastError = QStringLiteral("Output vector is null");
        return false;
    }

    if (count <= 0) {
        values->clear();
        m_lastError.clear();
        return true;
    }

    if (!ensureConnected(slaveId)) {
        return false;
    }

    QVector<uint8_t> rawValues(count, 0);
    if (modbus_read_bits(m_context, startAddress, count, rawValues.data()) == -1) {
        m_lastError = resolveErrorText(QStringLiteral("Failed to read coil block from %1 count %2")
                                       .arg(startAddress)
                                       .arg(count));
        closeContext();
        return false;
    }

    values->clear();
    values->reserve(count);
    for (int index = 0; index < count; ++index) {
        values->append(rawValues.at(index) != 0);
    }

    m_lastError.clear();
    return true;
}

// 当前版本始终返回可用，预留后续串口检测扩展点。
bool ModbusRtuMaster::isAvailable() const
{
    return true;
}

// 返回最近一次 RTU 操作保留下来的错误信息。
QString ModbusRtuMaster::lastError() const
{
    return m_lastError;
}

// 首次访问时创建串口上下文，之后只在需要时切换从站号。
bool ModbusRtuMaster::ensureConnected(int slaveId)
{
    if (m_context != nullptr) {
        if (m_currentSlaveId == slaveId) {
            return true;
        }

        if (modbus_set_slave(m_context, slaveId) == -1) {
            m_lastError = resolveErrorText(QStringLiteral("Failed to switch slave id to %1").arg(slaveId));
            closeContext();
            return false;
        }

        m_currentSlaveId = slaveId;
        return true;
    }

    const QByteArray portNameBytes = m_portName.toLocal8Bit();
    m_context = modbus_new_rtu(portNameBytes.constData(),
                               kDefaultBaudRate,
                               kDefaultParity,
                               kDefaultDataBits,
                               kDefaultStopBits);
    if (m_context == nullptr) {
        m_lastError = resolveErrorText(QStringLiteral("Failed to create RTU context for %1").arg(m_portName));
        return false;
    }

    modbus_set_response_timeout(m_context, kResponseTimeoutSec, kResponseTimeoutUsec);
    modbus_set_byte_timeout(m_context, kByteTimeoutSec, kByteTimeoutUsec);
    modbus_set_error_recovery(m_context,
                              static_cast<modbus_error_recovery_mode>(
                                  MODBUS_ERROR_RECOVERY_LINK | MODBUS_ERROR_RECOVERY_PROTOCOL));

    if (modbus_set_slave(m_context, slaveId) == -1) {
        m_lastError = resolveErrorText(QStringLiteral("Failed to set slave id to %1").arg(slaveId));
        closeContext();
        return false;
    }

    if (modbus_connect(m_context) == -1) {
        m_lastError = resolveErrorText(QStringLiteral("Failed to open serial port %1").arg(m_portName));
        closeContext();
        return false;
    }

    m_currentSlaveId = slaveId;
    m_lastError.clear();
    return true;
}

// 统一关闭并释放底层 RTU 上下文。
void ModbusRtuMaster::closeContext()
{
    if (m_context == nullptr) {
        m_currentSlaveId = -1;
        return;
    }

    modbus_close(m_context);
    modbus_free(m_context);

    m_context = nullptr;
    m_currentSlaveId = -1;
}

// 优先展示 libmodbus 返回的系统错误，提升排障效率。
QString ModbusRtuMaster::resolveErrorText(const QString &fallback) const
{
    const char *errorText = modbus_strerror(errno);
    if (errorText != nullptr && errorText[0] != '\0') {
        return QString::fromLocal8Bit(errorText);
    }

    return fallback;
}

// 将界面中的业务键统一映射到现场 PLC 约定的线圈地址。
void ModbusRtuMaster::initializeCoilMap()
{
    for (int index = 1; index <= 9; ++index) {
        CoilTarget target;
        target.slaveId = kUnifiedBusSlaveId;
        target.coilAddress = index - 1;
        m_coilMap.insert(QStringLiteral("pump%1Open").arg(index), target);
    }

    for (int index = 1; index <= 15; ++index) {
        CoilTarget target;
        target.slaveId = kUnifiedBusSlaveId;
        target.coilAddress = 100 + index - 1;
        m_coilMap.insert(QStringLiteral("valve%1Open").arg(index), target);
    }

    const QStringList equipmentKeys = {
        QStringLiteral("heaterState"),
        QStringLiteral("uasbState"),
        QStringLiteral("mbrState"),
        QStringLiteral("facMembraneEnabled"),
        QStringLiteral("facTowerEnabled")
    };

    for (int index = 0; index < equipmentKeys.size(); ++index) {
        CoilTarget target;
        target.slaveId = kUnifiedBusSlaveId;
        target.coilAddress = 50 + index;
        m_coilMap.insert(equipmentKeys.at(index), target);
    }
}
