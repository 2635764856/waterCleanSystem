import QtQuick 2.12
import QtQuick.Controls 2.12
Item {
    id: root

    // 默认比例：宽矩形 (非常适合管式设备的展示)
    implicitWidth: 320
    implicitHeight: 160

    // ── 核心状态属性 ────────────────────────────
    // 0 = 关闭 (Closed), 1 = 打开 (Heating), 2 = 故障 (Fault)
    property int deviceState: 0
    property bool interactive: true
    property bool autoToggleState: true
    signal deviceClicked()
    property string deviceName: "进水加热器"

    // ── 状态颜色定义 ──────────────────────────
    readonly property color colOn: "#FF6D00"    // 运行：炽热橙红
    readonly property color colOff: "#546E7A"   // 停机：冷金属灰
    readonly property color colFault: "#E53935" // 故障：危险红

    readonly property color activeColor: {
        if (deviceState === 1) return colOn;
        if (deviceState === 2) return colFault;
        return colOff;
    }

    readonly property string stateText: {
        if (deviceState === 1) return "HEATING"
        if (deviceState === 2) return "FAULT"
        return "STOPPED"
    }

    // ====================================================
    // 1. 中间加热管区域 (Tubes Area) - 放在底层，让罐头压住管子边缘
    // ====================================================
    Item {
        id: tubesArea
        // 使得加热管恰好插入到左右分配罐的中心
        anchors.left: leftHeader.horizontalCenter
        anchors.right: rightHeader.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height * 0.8

        Column {
            anchors.centerIn: parent
            spacing: root.height * 0.05 // 管子之间的间距

            // 定义单根加热管的组件
            Component {
                id: tubeComp
                Rectangle {
                    width: tubesArea.width
                    height: root.height * 0.12
                    color: "#1E272C" // 暗色外管壁
                    border.color: activeColor
                    border.width: Math.max(1, root.height * 0.02)
                    radius: height / 2
                    Behavior on border.color { ColorAnimation { duration: 400 } }

                    // 内部电热丝发光效果
                    Rectangle {
                        width: parent.width * 0.95
                        height: parent.height * 0.25
                        anchors.centerIn: parent
                        color: root.deviceState === 1 ? "#FFF3E0" : "#37474F" // 开启时发炽白光
                        radius: height / 2

                        // 加热时的呼吸辉光
                        opacity: root.deviceState === 1 ? 0.9 : 0.2
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: root.deviceState === 1
                            NumberAnimation { from: 0.6; to: 1.0; duration: 800 }
                            NumberAnimation { from: 1.0; to: 0.6; duration: 800 }
                        }
                        Behavior on color { ColorAnimation { duration: 400 } }
                    }
                }
            }

            // 1. 顶部加热管
            Loader { sourceComponent: tubeComp }

            // 2. 中间加热管
            Loader { sourceComponent: tubeComp }

            // 3. 中间垂直省略号 (表示多余的加热管)
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.height * 0.025
                Repeater {
                    model: 3
                    Rectangle {
                        width: root.height * 0.03
                        height: width
                        radius: width / 2
                        color: activeColor
                        Behavior on color { ColorAnimation { duration: 400 } }
                    }
                }
            }

            // 4. 底部加热管
            Loader { sourceComponent: tubeComp }
        }
    }

    // ====================================================
    // 2. 左右分配罐 (Manifold Headers)
    // ====================================================
    Rectangle {
        id: leftHeader
        width: root.width * 0.08
        height: root.height * 0.8
        anchors.left: inletPipe.right
        anchors.verticalCenter: parent.verticalCenter
        color: "#263238"
        radius: width * 0.4
        border.color: activeColor
        border.width: Math.max(2, root.width * 0.015)
        Behavior on border.color { ColorAnimation { duration: 400 } }
    }

    Rectangle {
        id: rightHeader
        width: root.width * 0.08
        height: root.height * 0.8
        anchors.right: outletPipe.left
        anchors.verticalCenter: parent.verticalCenter
        color: "#263238"
        radius: width * 0.4
        border.color: activeColor
        border.width: Math.max(2, root.width * 0.015)
        Behavior on border.color { ColorAnimation { duration: 400 } }
    }

    // ====================================================
    // 3. 进水管与出水管 (带左进右出流动动画)
    // ====================================================
    // 左侧进水管 (Inlet)
    Rectangle {
        id: inletPipe
        width: root.width * 0.12
        height: root.height * 0.15
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        color: "#1E272C"
        border.color: activeColor
        border.width: Math.max(1, root.height * 0.02)
        clip: true
        Behavior on border.color { ColorAnimation { duration: 400 } }

        // 冷水流入动画块 (蓝色)
        Rectangle {
            width: parent.height * 0.4
            height: parent.height * 0.4
            anchors.verticalCenter: parent.verticalCenter
            radius: width / 2
            color: "#03A9F4" // 进水是冷水（蓝色）
            opacity: root.deviceState === 1 ? 0.8 : 0

            NumberAnimation on x {
                from: -width
                to: inletPipe.width
                duration: 800
                loops: Animation.Infinite
                running: root.deviceState === 1
            }
        }
    }

    // 右侧出水管 (Outlet)
    Rectangle {
        id: outletPipe
        width: root.width * 0.12
        height: root.height * 0.15
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        color: "#1E272C"
        border.color: activeColor
        border.width: Math.max(1, root.height * 0.02)
        clip: true
        Behavior on border.color { ColorAnimation { duration: 400 } }

        // 热水流出动画块 (橙色)
        Rectangle {
            width: parent.height * 0.4
            height: parent.height * 0.4
            anchors.verticalCenter: parent.verticalCenter
            radius: width / 2
            color: "#FFCA28" // 出水是被加热的热水（橙黄色）
            opacity: root.deviceState === 1 ? 0.8 : 0

            NumberAnimation on x {
                from: -width
                to: outletPipe.width
                duration: 800
                loops: Animation.Infinite
                running: root.deviceState === 1
            }
        }
    }

    // ====================================================
    // 4. 底部状态与设备名称
    // ====================================================
    Text {
        anchors.top: leftHeader.bottom
        anchors.topMargin: root.height * 0.06
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.deviceName + " [" + root.stateText + "]"
        color: activeColor
        font.pixelSize: root.height * 0.12
        font.bold: true
        font.letterSpacing: 1.2
        Behavior on color { ColorAnimation { duration: 400 } }
    }

    // ====================================================
    // 5. 点击控制交互 (受保护逻辑)
    // ====================================================
    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        onClicked: {
            root.deviceClicked()
            // 点击仅在 关闭(0) 和 打开(1) 之间切换。故障(2)锁定。
            if (root.autoToggleState && root.deviceState !== 2) {
                root.deviceState = (root.deviceState === 0) ? 1 : 0;
            } else if (root.autoToggleState) {
                console.log(root.deviceName + " 处于故障锁定状态，请先排除故障！");
            }
        }

        // 轻微缩放的按键反馈
        onPressed: root.scale = 0.96
        onReleased: root.scale = 1.0
    }
    Behavior on scale { NumberAnimation { duration: 100 } }
}
