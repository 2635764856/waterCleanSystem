#ifndef CONNECTIONITEM_H
#define CONNECTIONITEM_H

#include <QGraphicsPathItem>
#include <QPointer>
#include <QVariantMap>

class DeviceItem;

// 表示两个设备之间的可持久化连线图元。
class ConnectionItem : public QGraphicsPathItem
{
public:
    // 在两个设备节点之间创建一条曲线连线。
    ConnectionItem(DeviceItem *source, DeviceItem *target, QGraphicsItem *parent = nullptr);
    // 析构时从两端设备节点注销自身。
    ~ConnectionItem() override;

    // 返回连线起点设备。
    DeviceItem *sourceItem() const;
    // 返回连线终点设备。
    DeviceItem *targetItem() const;
    // 返回连线是否已进入销毁流程。
    bool isDestroying() const;
    // 将连线从两端设备中解绑。
    void detach();
    // 标记这条连线已进入销毁流程。
    void markDestroying();
    // 依据两端设备位置重新计算曲线路径。
    void updatePath();
    // 将连线导出为可持久化字典。
    QVariantMap toVariantMap() const;

private:
    QPointer<DeviceItem> m_source;
    QPointer<DeviceItem> m_target;
    bool m_destroying = false;
};

#endif // CONNECTIONITEM_H
