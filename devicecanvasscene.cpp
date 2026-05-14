#include "devicecanvasscene.h"

#include "connectionitem.h"
#include "deviceitem.h"

#include <QGraphicsItem>
#include <QGraphicsLineItem>
#include <QGraphicsSceneMouseEvent>
#include <QIcon>
#include <QMap>
#include <QMetaObject>
#include <QPainter>
#include <QPen>
#include <QPixmap>
#include <QSet>
#include <QtAlgorithms>
#include <QVariantMap>

namespace {

// 定义整个设备布置画布的固定尺寸和分区间距。
constexpr qreal kSceneWidth = 1600.0;
constexpr qreal kSceneHeight = 900.0;
constexpr qreal kSectionGap = 20.0;
constexpr qreal kSectionMargin = 24.0;
constexpr qreal kSectionTitleHeight = 40.0;

// 计算上半部分生化处理区的矩形范围。
QRectF biochemicalAreaRect()
{
    const qreal availableHeight = kSceneHeight - kSectionMargin * 2.0 - kSectionGap;
    const qreal sectionHeight = availableHeight / 2.0;
    return QRectF(kSectionMargin,
                  kSectionMargin,
                  kSceneWidth - kSectionMargin * 2.0,
                  sectionHeight);
}

// 计算下半部分高级处理区的矩形范围。
QRectF nanofiltrationAreaRect()
{
    const QRectF topRect = biochemicalAreaRect();
    return QRectF(topRect.left(),
                  topRect.bottom() + kSectionGap,
                  topRect.width(),
                  topRect.height());
}

// 把设备中心点约束在所属工艺区域范围内。
QPointF clampToArea(const QPointF &centerPos, const QSizeF &itemSize, const QRectF &areaRect)
{
    const qreal halfWidth = itemSize.width() / 2.0;
    const qreal halfHeight = itemSize.height() / 2.0;

    return QPointF(qBound(areaRect.left() + halfWidth, centerPos.x(), areaRect.right() - halfWidth),
                   qBound(areaRect.top() + kSectionTitleHeight + halfHeight,
                          centerPos.y(),
                          areaRect.bottom() - halfHeight));
}

}

// 初始化固定场景大小并关闭默认索引以减少动态图元开销。
DeviceCanvasScene::DeviceCanvasScene(QObject *parent)
    : QGraphicsScene(parent)
{
    setSceneRect(0, 0, kSceneWidth, kSceneHeight);
    setItemIndexMethod(QGraphicsScene::NoIndex);
}

// 新增设备时会自动按 Y 位置归入对应工艺分区并限制越界。
DeviceItem *DeviceCanvasScene::addDeviceItem(const QString &name,
                                             const QIcon &icon,
                                             const QPointF &scenePos,
                                             const QString &iconPath)
{
    const QPixmap pixmap = icon.pixmap(100, 100);
    if (pixmap.isNull()) {
        return nullptr;
    }

    DeviceItem *item = new DeviceItem(name, pixmap, iconPath);
    addItem(item);
    m_deviceItems.append(item);
    const QRectF targetArea = scenePos.y() <= sceneRect().center().y()
            ? biochemicalAreaRect()
            : nanofiltrationAreaRect();
    const QPointF clampedCenter = clampToArea(scenePos, item->contentSize(), targetArea);
    item->setPos(clampedCenter - QPointF(item->contentSize().width() / 2.0,
                                         item->contentSize().height() / 2.0));
    return item;
}

// 同时处理选中的设备和连线，保证删除关系完整。
void DeviceCanvasScene::deleteSelectedItems()
{
    clearPreviewLine();
    m_connectionStartItem = nullptr;

    QList<DeviceItem *> devicesToDelete;
    QList<ConnectionItem *> selectedConnections;

    const QList<DeviceItem *> deviceSnapshot = m_deviceItems;
    for (DeviceItem *deviceItem : deviceSnapshot) {
        if (deviceItem && deviceItem->isSelected()) {
            devicesToDelete.append(deviceItem);
        }
    }

    const QList<ConnectionItem *> connectionSnapshot = m_connectionItems;
    for (ConnectionItem *connectionItem : connectionSnapshot) {
        if (connectionItem && !connectionItem->isDestroying() && connectionItem->isSelected()) {
            selectedConnections.append(connectionItem);
        }
    }

    if (devicesToDelete.isEmpty() && selectedConnections.isEmpty()) {
        return;
    }

    clearSelection();

    for (DeviceItem *device : devicesToDelete) {
        if (m_deviceItems.contains(device)) {
            destroyDeviceItem(device);
        }
    }

    for (ConnectionItem *connection : selectedConnections) {
        if (m_connectionItems.contains(connection) && !connection->isDestroying()) {
            destroyConnectionItem(connection);
        }
    }
}

// 序列化全部设备节点，用于配置保存。
QVariantList DeviceCanvasScene::saveDevices() const
{
    QVariantList devices;
    for (DeviceItem *deviceItem : m_deviceItems) {
        if (deviceItem) {
            devices.append(deviceItem->toVariantMap());
        }
    }
    return devices;
}

// 序列化全部有效连线，用于配置保存。
QVariantList DeviceCanvasScene::saveConnections() const
{
    QVariantList connections;
    for (ConnectionItem *connectionItem : m_connectionItems) {
        if (!connectionItem) {
            continue;
        }
        DeviceItem *source = connectionItem->sourceItem();
        DeviceItem *target = connectionItem->targetItem();
        if (!source || !target || source == target) {
            continue;
        }

        connections.append(connectionItem->toVariantMap());
    }
    return connections;
}

// 先恢复设备，再按设备 id 关系恢复连线。
void DeviceCanvasScene::loadCanvas(const QVariantList &devices, const QVariantList &connections)
{
    clearCanvas();

    QMap<QString, DeviceItem *> deviceMap;
    for (const QVariant &deviceVariant : devices) {
        const QVariantMap deviceData = deviceVariant.toMap();
        const QString deviceId = deviceData.value(QStringLiteral("id")).toString();
        const QString name = deviceData.value(QStringLiteral("name")).toString();
        const QString iconPath = deviceData.value(QStringLiteral("iconPath")).toString();
        const QPointF scenePos(deviceData.value(QStringLiteral("x")).toDouble(),
                               deviceData.value(QStringLiteral("y")).toDouble());
        const QIcon icon(iconPath);
        if (name.isEmpty() || icon.isNull()) {
            continue;
        }

        const QPixmap pixmap = icon.pixmap(100, 100);
        if (pixmap.isNull()) {
            continue;
        }

        DeviceItem *item = new DeviceItem(name, pixmap, iconPath, deviceId);
        addItem(item);
        m_deviceItems.append(item);
        item->setPos(scenePos);
        deviceMap.insert(item->id(), item);
    }

    for (const QVariant &connectionVariant : connections) {
        const QVariantMap connectionData = connectionVariant.toMap();
        DeviceItem *sourceItem = deviceMap.value(connectionData.value(QStringLiteral("sourceId")).toString(), nullptr);
        DeviceItem *targetItem = deviceMap.value(connectionData.value(QStringLiteral("targetId")).toString(), nullptr);
        createConnectionItem(sourceItem, targetItem);
    }
}

// 清空场景前先断开临时连线与选择状态。
void DeviceCanvasScene::clearCanvas()
{
    clearPreviewLine();
    m_connectionStartItem = nullptr;
    clearSelection();

    const QList<ConnectionItem *> connectionsToDelete = m_connectionItems;
    for (ConnectionItem *connection : connectionsToDelete) {
        if (connection && !connection->isDestroying()) {
            destroyConnectionItem(connection);
        }
    }

    const QList<DeviceItem *> devicesToDelete = m_deviceItems;
    for (DeviceItem *device : devicesToDelete) {
        if (device) {
            destroyDeviceItem(device);
        }
    }

    m_connectionItems.clear();
    m_deviceItems.clear();
}

// 绘制生化区和纳滤区的背景卡片与标题。
void DeviceCanvasScene::drawBackground(QPainter *painter, const QRectF &rect)
{
    Q_UNUSED(rect)

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing, true);
    painter->fillRect(sceneRect(), QColor("#eef3f8"));

    const QRectF topRect = biochemicalAreaRect();
    const QRectF bottomRect = nanofiltrationAreaRect();

    painter->setPen(QPen(QColor("#9fb3c8"), 1.5));
    painter->setBrush(QColor("#f7fbff"));
    painter->drawRoundedRect(topRect, 16.0, 16.0);

    painter->setBrush(QColor("#f8fcf6"));
    painter->drawRoundedRect(bottomRect, 16.0, 16.0);

    painter->setPen(QPen(QColor("#3a5166"), 1.0));
    painter->setBrush(QColor("#dbe9f6"));
    painter->drawRoundedRect(QRectF(topRect.left() + 16.0,
                                    topRect.top() + 12.0,
                                    180.0,
                                    32.0), 12.0, 12.0);
    painter->drawText(QRectF(topRect.left() + 16.0,
                             topRect.top() + 12.0,
                             180.0,
                             32.0),
                      Qt::AlignCenter,
                      QStringLiteral("生化处理区"));

    painter->setBrush(QColor("#dff0df"));
    painter->drawRoundedRect(QRectF(bottomRect.left() + 16.0,
                                    bottomRect.top() + 12.0,
                                    220.0,
                                    32.0), 12.0, 12.0);
    painter->drawText(QRectF(bottomRect.left() + 16.0,
                             bottomRect.top() + 12.0,
                             220.0,
                             32.0),
                      Qt::AlignCenter,
                      QStringLiteral("纳滤渗透处理区"));

    painter->restore();
}

// 按住 Ctrl 左键点击设备时进入临时连线模式。
void DeviceCanvasScene::mousePressEvent(QGraphicsSceneMouseEvent *event)
{
    if (event->button() == Qt::LeftButton && (event->modifiers() & Qt::ControlModifier)) {
        DeviceItem *startItem = qgraphicsitem_cast<DeviceItem *>(itemAt(event->scenePos(), QTransform()));
        if (startItem) {
            m_connectionStartItem = startItem;
            if (!m_previewLine) {
                m_previewLine = addLine(QLineF(startItem->connectionAnchor(), event->scenePos()),
                                        QPen(QColor("#4a90e2"), 2.0, Qt::DashLine));
                m_previewLine->setZValue(0.5);
            }
            event->accept();
            return;
        }
    }

    QGraphicsScene::mousePressEvent(event);
}

// 连线拖拽过程中实时更新预览线段。
void DeviceCanvasScene::mouseMoveEvent(QGraphicsSceneMouseEvent *event)
{
    if (m_connectionStartItem && m_previewLine) {
        m_previewLine->setLine(QLineF(m_connectionStartItem->connectionAnchor(), event->scenePos()));
        event->accept();
        return;
    }

    QGraphicsScene::mouseMoveEvent(event);
}

// 鼠标释放时根据终点设备决定是否生成正式连线。
void DeviceCanvasScene::mouseReleaseEvent(QGraphicsSceneMouseEvent *event)
{
    if (m_connectionStartItem && event->button() == Qt::LeftButton) {
        DeviceItem *endItem = qgraphicsitem_cast<DeviceItem *>(itemAt(event->scenePos(), QTransform()));
        finishConnection(endItem);
        event->accept();
        return;
    }

    QGraphicsScene::mouseReleaseEvent(event);
}

// 合法起点和终点之间才会创建新连线。
void DeviceCanvasScene::finishConnection(DeviceItem *endItem)
{
    if (m_connectionStartItem && endItem && endItem != m_connectionStartItem) {
        createConnectionItem(m_connectionStartItem, endItem);
    }

    clearPreviewLine();
    m_connectionStartItem = nullptr;
}

// 清掉当前用于拖拽反馈的临时预览线。
void DeviceCanvasScene::clearPreviewLine()
{
    if (!m_previewLine) {
        return;
    }

    removeItem(m_previewLine);
    delete m_previewLine;
    m_previewLine = nullptr;
}

// 避免自连和重复连线，成功后加入场景管理列表。
ConnectionItem *DeviceCanvasScene::createConnectionItem(DeviceItem *sourceItem, DeviceItem *targetItem)
{
    if (!sourceItem || !targetItem || sourceItem == targetItem || hasConnection(sourceItem, targetItem)) {
        return nullptr;
    }

    ConnectionItem *connectionItem = new ConnectionItem(sourceItem, targetItem);
    addItem(connectionItem);
    m_connectionItems.append(connectionItem);
    connectionItem->updatePath();
    return connectionItem;
}

// 断开设备引用后延迟 delete，规避图元回调期直接释放的风险。
void DeviceCanvasScene::destroyConnectionItem(ConnectionItem *connectionItem)
{
    if (!connectionItem || connectionItem->isDestroying()) {
        return;
    }

    connectionItem->markDestroying();
    connectionItem->detach();
    connectionItem->setSelected(false);
    m_connectionItems.removeAll(connectionItem);
    if (connectionItem->scene() == this) {
        removeItem(connectionItem);
    }
    QMetaObject::invokeMethod(this, [connectionItem]() {
        delete connectionItem;
    }, Qt::QueuedConnection);
}

// 删除设备前先递归删除所有关联连线。
void DeviceCanvasScene::destroyDeviceItem(DeviceItem *deviceItem)
{
    if (!deviceItem) {
        return;
    }

    const QList<ConnectionItem *> relatedConnections = deviceItem->connections();
    for (ConnectionItem *connectionItem : relatedConnections) {
        if (connectionItem && !connectionItem->isDestroying()) {
            destroyConnectionItem(connectionItem);
        }
    }

    if (m_connectionStartItem == deviceItem) {
        m_connectionStartItem = nullptr;
    }

    deviceItem->setSelected(false);
    m_deviceItems.removeAll(deviceItem);
    if (deviceItem->scene() == this) {
        removeItem(deviceItem);
    }
    QMetaObject::invokeMethod(this, [deviceItem]() {
        delete deviceItem;
    }, Qt::QueuedConnection);
}

// 连线视为无向关系，反向重复也会被拦截。
bool DeviceCanvasScene::hasConnection(DeviceItem *sourceItem, DeviceItem *targetItem) const
{
    for (ConnectionItem *connectionItem : m_connectionItems) {
        if (!connectionItem || connectionItem->isDestroying()) {
            continue;
        }

        const bool sameDirection = connectionItem->sourceItem() == sourceItem
                                   && connectionItem->targetItem() == targetItem;
        const bool reverseDirection = connectionItem->sourceItem() == targetItem
                                      && connectionItem->targetItem() == sourceItem;
        if (sameDirection || reverseDirection) {
            return true;
        }
    }

    return false;
}
