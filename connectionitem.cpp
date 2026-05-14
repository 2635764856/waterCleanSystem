#include "connectionitem.h"

#include "deviceitem.h"

#include <QPainterPath>
#include <QPen>

// 创建一条连接两端设备的曲线连线，并向两端登记自己。
ConnectionItem::ConnectionItem(DeviceItem *source, DeviceItem *target, QGraphicsItem *parent)
    : QGraphicsPathItem(parent)
    , m_source(source)
    , m_target(target)
{
    setFlags(QGraphicsItem::ItemIsSelectable);
    setZValue(0.0);
    setPen(QPen(QColor("#2b6cb0"), 3.0, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));

    if (m_source) {
        m_source->addConnection(this);
    }
    if (m_target) {
        m_target->addConnection(this);
    }

    updatePath();
}

// 析构时从源设备和目标设备上注销自身。
ConnectionItem::~ConnectionItem()
{
    if (m_source) {
        m_source->removeConnection(this);
    }
    if (m_target) {
        m_target->removeConnection(this);
    }
}

// 返回连线起点设备。
DeviceItem *ConnectionItem::sourceItem() const
{
    return m_source.data();
}

// 返回连线终点设备。
DeviceItem *ConnectionItem::targetItem() const
{
    return m_target.data();
}

// 判断该连线是否已进入销毁流程。
bool ConnectionItem::isDestroying() const
{
    return m_destroying;
}

// 从两端设备节点解除引用，避免删除时悬挂。
void ConnectionItem::detach()
{
    if (m_source) {
        m_source->removeConnection(this);
        m_source.clear();
    }
    if (m_target) {
        m_target->removeConnection(this);
        m_target.clear();
    }
}

// 标记连线即将被删除，避免重复处理。
void ConnectionItem::markDestroying()
{
    m_destroying = true;
}

// 使用三次贝塞尔曲线让连线视觉更平滑。
void ConnectionItem::updatePath()
{
    if (!m_source || !m_target || m_source == m_target) {
        setPath(QPainterPath());
        return;
    }

    const QPointF start = m_source->connectionAnchor();
    const QPointF end = m_target->connectionAnchor();
    const qreal dx = qAbs(end.x() - start.x());
    const qreal ctrlOffset = qMax<qreal>(50.0, dx * 0.5);

    QPainterPath path(start);
    path.cubicTo(QPointF(start.x() + ctrlOffset, start.y()),
                 QPointF(end.x() - ctrlOffset, end.y()),
                 end);
    setPath(path);
}

// 导出连线两端设备 id，用于配置持久化。
QVariantMap ConnectionItem::toVariantMap() const
{
    QVariantMap data;
    if (!m_source || !m_target || m_source == m_target) {
        return data;
    }

    if (m_source) {
        data.insert(QStringLiteral("sourceId"), m_source->id());
    }
    if (m_target) {
        data.insert(QStringLiteral("targetId"), m_target->id());
    }
    return data;
}
