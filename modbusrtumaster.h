#ifndef MODBUSRTUMASTER_H
#define MODBUSRTUMASTER_H

#include <QObject>
#include <QHash>
#include <QString>
#include <QVector>

struct _modbus;
typedef struct _modbus modbus_t;

// 封装 RTU 主站的线圈读写能力，供工艺后台同步离散量状态。
class ModbusRtuMaster : public QObject
{
    Q_OBJECT

public:
    // 初始化串口参数与设备键到线圈地址的映射关系。
    explicit ModbusRtuMaster(QObject *parent = nullptr);
    // 析构时释放 libmodbus 上下文与串口句柄。
    ~ModbusRtuMaster() override;

    // 按业务键名写入单个线圈状态。
    bool writeCoil(const QString &deviceKey, bool enabled);
    // 按业务键名读取单个线圈状态。
    bool readCoil(const QString &deviceKey, bool *enabled);
    // 按起始地址批量读取一段线圈状态。
    bool readCoils(int startAddress, int count, QVector<bool> *values, int slaveId = 1);
    // 返回当前 Modbus 功能是否可用。
    bool isAvailable() const;
    // 返回最近一次 Modbus 操作失败原因。
    QString lastError() const;

private:
    // 保存单个业务量对应的从站号与线圈地址。
    struct CoilTarget {
        int slaveId = 1;
        int coilAddress = 0;
    };

    // 确保串口已连接且从站号切换正确。
    bool ensureConnected(int slaveId);
    // 关闭并释放当前 libmodbus 上下文。
    void closeContext();
    // 优先返回系统层错误文本，失败时回退到自定义说明。
    QString resolveErrorText(const QString &fallback) const;
    // 初始化业务键名到线圈地址的映射表。
    void initializeCoilMap();

private:
    modbus_t *m_context;
    QHash<QString, CoilTarget> m_coilMap;
    QString m_lastError;
    QString m_portName;
    int m_currentSlaveId;
};

#endif // MODBUSRTUMASTER_H
