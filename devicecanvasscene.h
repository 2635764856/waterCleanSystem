#ifndef DEVICECANVASSCENE_H
#define DEVICECANVASSCENE_H

#include <QGraphicsScene>
#include <QList>
#include <QPointer>
#include <QString>
#include <QVariantList>

class QGraphicsLineItem;
class QPainter;
class QRectF;
class DeviceItem;
class ConnectionItem;
class QIcon;
class QGraphicsSceneMouseEvent;
class QPointF;

// 管理设备布置画布中的图元、连线与交互逻辑。
class DeviceCanvasScene : public QGraphicsScene
{
    Q_OBJECT

public:
    // 初始化固定尺寸的设备布置场景。
    explicit DeviceCanvasScene(QObject *parent = nullptr);

    // 在指定场景坐标处新增一个设备图元。
    DeviceItem *addDeviceItem(const QString &name,
                              const QIcon &icon,
                              const QPointF &scenePos,
                              const QString &iconPath = QString());
    // 删除当前选中的设备与连线。
    void deleteSelectedItems();
    // 导出当前全部设备图元数据。
    QVariantList saveDevices() const;
    // 导出当前全部连线数据。
    QVariantList saveConnections() const;
    // 按保存数据重建设备布置画布。
    void loadCanvas(const QVariantList &devices, const QVariantList &connections);
    // 清空场景中的全部设备和连线。
    void clearCanvas();

protected:
    // 绘制生化区与高级处理区背景分区。
    void drawBackground(QPainter *painter, const QRectF &rect) override;
    // 处理 Ctrl+左键起始连线的交互。
    void mousePressEvent(QGraphicsSceneMouseEvent *event) override;
    // 更新临时预览连线。
    void mouseMoveEvent(QGraphicsSceneMouseEvent *event) override;
    // 完成或取消当前连线操作。
    void mouseReleaseEvent(QGraphicsSceneMouseEvent *event) override;

private:
    // 在两个设备之间创建正式连线。
    ConnectionItem *createConnectionItem(DeviceItem *sourceItem, DeviceItem *targetItem);
    // 安全销毁一条连线。
    void destroyConnectionItem(ConnectionItem *connectionItem);
    // 安全销毁一个设备及其关联连线。
    void destroyDeviceItem(DeviceItem *deviceItem);
    // 判断两个设备之间是否已经存在连线。
    bool hasConnection(DeviceItem *sourceItem, DeviceItem *targetItem) const;
    // 根据终点设备结束一次连线交互。
    void finishConnection(DeviceItem *endItem);
    // 清除当前的临时预览线。
    void clearPreviewLine();

    QList<DeviceItem *> m_deviceItems;
    QList<ConnectionItem *> m_connectionItems;
    QPointer<DeviceItem> m_connectionStartItem;
    QGraphicsLineItem *m_previewLine = nullptr;
};

#endif // DEVICECANVASSCENE_H
