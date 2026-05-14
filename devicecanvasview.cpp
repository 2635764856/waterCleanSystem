#include "devicecanvasview.h"

#include "devicecanvasscene.h"

#include <QDataStream>
#include <QDragEnterEvent>
#include <QDragMoveEvent>
#include <QDropEvent>
#include <QIcon>
#include <QKeyEvent>
#include <QMap>
#include <QMimeData>
#include <QPainter>
#include <QTimer>
#include <QVariant>

namespace {

// 列表拖拽到画布时使用的内部 Mime 类型和扩展角色。
const char *kDeviceMimeType = "application/x-qabstractitemmodeldatalist";
const int kDeviceIconPathRole = Qt::UserRole + 1;

}

// 初始化画布视图和默认场景，并开启拖拽与框选能力。
DeviceCanvasView::DeviceCanvasView(QWidget *parent)
    : QGraphicsView(parent)
{
    DeviceCanvasScene *scene = new DeviceCanvasScene(this);
    setScene(scene);

    setAcceptDrops(true);
    setDragMode(QGraphicsView::RubberBandDrag);
    setFocusPolicy(Qt::StrongFocus);
    setRenderHint(QPainter::Antialiasing, true);
    setRenderHint(QPainter::SmoothPixmapTransform, true);
    setViewportUpdateMode(QGraphicsView::BoundingRectViewportUpdate);
}

// 返回绑定在视图上的设备场景对象。
DeviceCanvasScene *DeviceCanvasView::deviceScene() const
{
    return qobject_cast<DeviceCanvasScene *>(scene());
}

// 把外部传入的设备信息转交场景创建图元。
void DeviceCanvasView::addDevice(const QString &name,
                                 const QIcon &icon,
                                 const QPointF &scenePos,
                                 const QString &iconPath)
{
    if (deviceScene()) {
        deviceScene()->addDeviceItem(name, icon, scenePos, iconPath);
    }
}

// 仅接受来自设备列表的合法拖拽数据。
void DeviceCanvasView::dragEnterEvent(QDragEnterEvent *event)
{
    QString name;
    QIcon icon;
    if (tryDecodeDeviceMime(event->mimeData(), &name, &icon)) {
        event->acceptProposedAction();
        return;
    }

    QGraphicsView::dragEnterEvent(event);
}

// 拖动经过时持续校验 Mime 数据类型。
void DeviceCanvasView::dragMoveEvent(QDragMoveEvent *event)
{
    QString name;
    QIcon icon;
    if (tryDecodeDeviceMime(event->mimeData(), &name, &icon)) {
        event->acceptProposedAction();
        return;
    }

    QGraphicsView::dragMoveEvent(event);
}

// 放下时把拖拽条目实例化为场景中的设备节点。
void DeviceCanvasView::dropEvent(QDropEvent *event)
{
    QString name;
    QIcon icon;
    QString iconPath;
    if (tryDecodeDeviceMime(event->mimeData(), &name, &icon, &iconPath)) {
        addDevice(name, icon, mapToScene(event->pos()), iconPath);
        event->acceptProposedAction();
        return;
    }

    QGraphicsView::dropEvent(event);
}

// 通过删除键触发场景中选中图元的延迟删除。
void DeviceCanvasView::keyPressEvent(QKeyEvent *event)
{
    if (event->key() == Qt::Key_Delete || event->key() == Qt::Key_Backspace) {
        if (deviceScene() && !m_deletePending) {
            m_deletePending = true;
            QTimer::singleShot(0, this, [this]() {
                m_deletePending = false;
                if (deviceScene()) {
                    deviceScene()->deleteSelectedItems();
                }
            });
        }
        event->accept();
        return;
    }

    QGraphicsView::keyPressEvent(event);
}

// 从 QListView 默认拖拽格式中解析出设备名称与图标。
bool DeviceCanvasView::tryDecodeDeviceMime(const QMimeData *mimeData,
                                           QString *name,
                                           QIcon *icon,
                                           QString *iconPath) const
{
    if (!mimeData || !mimeData->hasFormat(kDeviceMimeType)) {
        return false;
    }

    QByteArray encoded = mimeData->data(kDeviceMimeType);
    QDataStream stream(&encoded, QIODevice::ReadOnly);

    while (!stream.atEnd()) {
        int row = -1;
        int column = -1;
        QMap<int, QVariant> roleDataMap;
        stream >> row >> column >> roleDataMap;

        const QString displayName = roleDataMap.value(Qt::DisplayRole).toString();
        const QIcon deviceIcon = qvariant_cast<QIcon>(roleDataMap.value(Qt::DecorationRole));
        if (!displayName.isEmpty() && !deviceIcon.isNull()) {
            if (name) {
                *name = displayName;
            }
            if (icon) {
                *icon = deviceIcon;
            }
            if (iconPath) {
                *iconPath = roleDataMap.value(kDeviceIconPathRole).toString();
            }
            return true;
        }
    }

    return false;
}

// 导出当前场景中的全部设备数据。
QVariantList DeviceCanvasView::saveDevices() const
{
    return deviceScene() ? deviceScene()->saveDevices() : QVariantList();
}

// 导出当前场景中的全部连线数据。
QVariantList DeviceCanvasView::saveConnections() const
{
    return deviceScene() ? deviceScene()->saveConnections() : QVariantList();
}

// 按配置数据恢复整张设备画布。
void DeviceCanvasView::loadCanvas(const QVariantList &devices, const QVariantList &connections)
{
    if (deviceScene()) {
        deviceScene()->loadCanvas(devices, connections);
    }
}

// 清空视图对应场景中的全部设备与连线。
void DeviceCanvasView::clearCanvas()
{
    if (deviceScene()) {
        deviceScene()->clearCanvas();
    }
}
