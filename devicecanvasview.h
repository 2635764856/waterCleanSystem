#ifndef DEVICECANVASVIEW_H
#define DEVICECANVASVIEW_H

#include <QGraphicsView>
#include <QString>
#include <QVariantList>

class DeviceCanvasScene;
class QDragEnterEvent;
class QDragMoveEvent;
class QDropEvent;
class QIcon;
class QKeyEvent;
class QMimeData;
class QPointF;

// 作为场景容器处理拖拽建模、删除快捷键等视图层交互。
class DeviceCanvasView : public QGraphicsView
{
    Q_OBJECT

public:
    // 初始化设备布置视图及其默认场景。
    explicit DeviceCanvasView(QWidget *parent = nullptr);

    // 返回当前绑定的设备布置场景。
    DeviceCanvasScene *deviceScene() const;
    // 向场景中添加一个设备图元。
    void addDevice(const QString &name,
                   const QIcon &icon,
                   const QPointF &scenePos,
                   const QString &iconPath = QString());
    // 导出当前场景中的设备数据。
    QVariantList saveDevices() const;
    // 导出当前场景中的连线数据。
    QVariantList saveConnections() const;
    // 按保存数据恢复整个画布。
    void loadCanvas(const QVariantList &devices, const QVariantList &connections);
    // 清空整个画布。
    void clearCanvas();

protected:
    // 判断拖入内容是否是支持的设备拖拽数据。
    void dragEnterEvent(QDragEnterEvent *event) override;
    // 处理拖拽经过视图时的接受逻辑。
    void dragMoveEvent(QDragMoveEvent *event) override;
    // 在放下时把设备实例化到场景中。
    void dropEvent(QDropEvent *event) override;
    // 监听删除键并转交场景执行删除。
    void keyPressEvent(QKeyEvent *event) override;

private:
    // 从模型拖拽 MimeData 中解析设备名称、图标和资源路径。
    bool tryDecodeDeviceMime(const QMimeData *mimeData,
                             QString *name,
                             QIcon *icon,
                             QString *iconPath = nullptr) const;

    bool m_deletePending = false;
};

#endif // DEVICECANVASVIEW_H
