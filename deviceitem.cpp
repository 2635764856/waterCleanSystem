#include "deviceitem.h"

#include "connectionitem.h"

#include <QPainter>
#include <QUuid>

namespace {

// 控制设备图元卡片在画布中的缩放和留白。
constexpr qreal kDeviceScale = 0.75;
constexpr qreal kPadding = 6.0;
constexpr qreal kLabelGap = 6.0;
constexpr qreal kMinWidth = 82.5;
constexpr qreal kTextHeight = 20.0;

}

// 用设备名称、图标和可选持久化信息构造一个可拖动节点。
DeviceItem::DeviceItem(const QString &name,
                       const QPixmap &pixmap,
                       const QString &iconPath,
                       const QString &deviceId,
                       QGraphicsItem *parent)
    : QGraphicsObject(parent)
    , m_id(deviceId.isEmpty() ? QUuid::createUuid().toString(QUuid::WithoutBraces) : deviceId)
    , m_name(name)
    , m_iconPath(iconPath)
    , m_pixmap(pixmap.scaled(qRound(pixmap.width() * kDeviceScale),
                             qRound(pixmap.height() * kDeviceScale),
                             Qt::KeepAspectRatio,
                             Qt::SmoothTransformation))
{
    const qreal bodyWidth = qMax(kMinWidth, qreal(m_pixmap.width()) + kPadding * 2.0);
    const qreal bodyHeight = m_pixmap.height() + kPadding * 2.0 + kLabelGap + kTextHeight;
    m_bounds = QRectF(0, 0, bodyWidth, bodyHeight);

    setFlags(QGraphicsItem::ItemIsMovable
             | QGraphicsItem::ItemIsSelectable
             | QGraphicsItem::ItemSendsGeometryChanges);
    setAcceptedMouseButtons(Qt::LeftButton);
    setZValue(1.0);
}

DeviceItem::~DeviceItem()
{
}

// 返回带少量外边距的边界，给选中描边留空间。
QRectF DeviceItem::boundingRect() const
{
    return m_bounds.adjusted(-2.0, -2.0, 2.0, 2.0);
}

// 绘制设备卡片底板、图标和名称标签。
void DeviceItem::paint(QPainter *painter,
                       const QStyleOptionGraphicsItem *,
                       QWidget *)
{
    painter->setRenderHint(QPainter::Antialiasing, true);

    const QRectF cardRect(0, 0, m_bounds.width(), m_bounds.height());
    painter->setPen(QPen(isSelected() ? QColor("#1f6feb") : QColor("#9aa4b2"),
                         isSelected() ? 2.0 : 1.0));
    painter->setBrush(QColor("#f7f9fc"));
    painter->drawRoundedRect(cardRect, 10.0, 10.0);

    const QRectF pixmapRect((m_bounds.width() - m_pixmap.width()) / 2.0,
                            kPadding,
                            m_pixmap.width(),
                            m_pixmap.height());
    painter->drawPixmap(pixmapRect.topLeft(), m_pixmap);

    const QRectF textRect(kPadding,
                          pixmapRect.bottom() + kLabelGap,
                          m_bounds.width() - kPadding * 2.0,
                          kTextHeight);
    painter->setPen(QColor("#222222"));
    painter->drawText(textRect, Qt::AlignCenter | Qt::TextWordWrap, m_name);
}

// 返回设备显示名称。
QString DeviceItem::name() const
{
    return m_name;
}

// 返回设备唯一标识。
QString DeviceItem::id() const
{
    return m_id;
}

// 返回设备图标资源路径。
QString DeviceItem::iconPath() const
{
    return m_iconPath;
}

// 连线始终取设备卡片中心点作为锚点。
QPointF DeviceItem::connectionAnchor() const
{
    return mapToScene(QPointF(m_bounds.width() / 2.0, m_bounds.height() / 2.0));
}

// 返回设备内容尺寸，便于场景做边界约束。
QSizeF DeviceItem::contentSize() const
{
    return m_bounds.size();
}

// 导出当前设备位置与基础属性，便于写入配置文件。
QVariantMap DeviceItem::toVariantMap() const
{
    QVariantMap data;
    data.insert(QStringLiteral("id"), m_id);
    data.insert(QStringLiteral("name"), m_name);
    data.insert(QStringLiteral("iconPath"), m_iconPath);
    data.insert(QStringLiteral("x"), pos().x());
    data.insert(QStringLiteral("y"), pos().y());
    return data;
}

// 返回当前设备关联的全部连线。
QList<ConnectionItem *> DeviceItem::connections() const
{
    return m_connections;
}

// 为设备记录一条新的连线引用。
void DeviceItem::addConnection(ConnectionItem *connection)
{
    if (!connection || m_connections.contains(connection)) {
        return;
    }
    m_connections.append(connection);
}

// 从设备上移除一条已删除或已断开的连线引用。
void DeviceItem::removeConnection(ConnectionItem *connection)
{
    m_connections.removeAll(connection);
}

// 设备移动后立即刷新所有关联曲线路径。
QVariant DeviceItem::itemChange(GraphicsItemChange change, const QVariant &value)
{
    if (change == QGraphicsItem::ItemPositionHasChanged) {
        updateConnections();
    }
    return QGraphicsObject::itemChange(change, value);
}

// 遍历通知全部关联连线重新计算贝塞尔路径。
void DeviceItem::updateConnections()
{
    for (ConnectionItem *connection : qAsConst(m_connections)) {
        if (connection && !connection->isDestroying()) {
            connection->updatePath();
        }
    }
}
