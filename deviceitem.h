#ifndef DEVICEITEM_H
#define DEVICEITEM_H

#include <QGraphicsObject>
#include <QList>
#include <QPointF>
#include <QPixmap>
#include <QRectF>
#include <QSizeF>
#include <QString>
#include <QVariantMap>

class ConnectionItem;
class QPainter;
class QStyleOptionGraphicsItem;
class QWidget;

// 表示画布中的单个设备节点，并负责同步自身关联连线。
class DeviceItem : public QGraphicsObject
{
    Q_OBJECT

public:
    // 使用名称、图标和可选资源路径创建一个设备节点。
    DeviceItem(const QString &name,
               const QPixmap &pixmap,
               const QString &iconPath = QString(),
               const QString &deviceId = QString(),
               QGraphicsItem *parent = nullptr);
    // 销毁设备节点对象。
    ~DeviceItem() override;

    // 返回设备图元的边界矩形。
    QRectF boundingRect() const override;
    // 绘制设备卡片、图标和标签文本。
    void paint(QPainter *painter,
               const QStyleOptionGraphicsItem *option,
               QWidget *widget = nullptr) override;

    // 返回设备唯一标识。
    QString id() const;
    // 返回设备显示名称。
    QString name() const;
    // 返回设备图标资源路径。
    QString iconPath() const;
    // 返回用于连线的场景锚点位置。
    QPointF connectionAnchor() const;
    // 返回设备内容区域尺寸。
    QSizeF contentSize() const;
    // 将设备状态导出为可持久化字典。
    QVariantMap toVariantMap() const;
    // 返回当前设备挂接的所有连线。
    QList<ConnectionItem *> connections() const;

    // 记录一条新关联的连线。
    void addConnection(ConnectionItem *connection);
    // 移除一条已断开的关联连线。
    void removeConnection(ConnectionItem *connection);

protected:
    // 在位置变化时联动刷新所有关联连线路径。
    QVariant itemChange(GraphicsItemChange change, const QVariant &value) override;

private:
    // 让所有关联连线重新计算贝塞尔曲线。
    void updateConnections();

    QString m_id;
    QString m_name;
    QString m_iconPath;
    QPixmap m_pixmap;
    QRectF m_bounds;
    QList<ConnectionItem *> m_connections;
};

#endif // DEVICEITEM_H
