import QtQuick 2.12

Item {
    id: root

    // 1. 使用 implicit 指定默认大小。这样外部调用时设置 width: 500 就能完美覆盖
    implicitWidth: 240
    implicitHeight: 260
    signal pumpClicked();
    property bool interactive: true
    // ── 核心状态属性 ─────────────────────────────────────
    property bool isOpen: false

    // ── 颜色配置 ─────────────────────────────────────────
    readonly property color colFrame:  isOpen ? "#0D47A1" : "#455A64"
    readonly property color colBg:     isOpen ? "#081D33" : "#263238"
    readonly property color colBlade:  isOpen ? "#42A5F5" : "#B0BEC5"

    // ====================================================
    // 1. 核心轮机 (完全比例化，支持无限缩放)
    // ====================================================
    Rectangle {
        id: turbineCasing
        // 宽度占整体的 92%
        width: root.width * 0.92
        height: width // 保持完美的圆形
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        // 顶部边距按高度比例动态计算
        anchors.topMargin: root.height * 0.04
        radius: width / 2

        color: colBg
        border.color: colFrame
        // 【关键】边框厚度按比例计算，而不是写死 12
        border.width: width * 0.05

        Behavior on color { ColorAnimation { duration: 300 } }
        Behavior on border.color { ColorAnimation { duration: 300 } }

        // 叶轮容器
        Item {
            id: impeller
            anchors.fill: parent
            // 【关键】边距按比例计算，防止叶片碰到边框
            anchors.margins: parent.width * 0.06

            NumberAnimation {
                target: impeller
                property: "rotation"
                from: 0
                to: 360
                duration: 500
                loops: Animation.Infinite
                running: root.isOpen
            }

            // 8片扇叶
            Repeater {
                model: 8
                Rectangle {
                    // 长度是容器半径
                    width: impeller.width / 2
                    // 【关键】叶片厚度按比例计算，不再是写死的 18
                    height: impeller.width * 0.08

                    x: impeller.width / 2
                    y: impeller.height / 2 - height / 2

                    color: colBlade
                    radius: height / 2

                    transformOrigin: Item.Left
                    rotation: index * (360 / 8)

                    Behavior on color { ColorAnimation { duration: 300 } }
                }
            }

            // 视觉中心小圆点
            Rectangle {
                // 【关键】中心圆点按比例计算
                width: impeller.width * 0.06
                height: width
                radius: width / 2
                anchors.centerIn: parent
                color: colFrame
                Behavior on color { ColorAnimation { duration: 300 } }
            }
        }
    }

    // ====================================================
    // 2. 极简底座 (比例化)
    // ====================================================
    Rectangle {
        id: baseFrame
        width: root.width * 0.75
        // 【关键】底座高度按比例计算
        height: root.height * 0.06
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: turbineCasing.bottom
        // 【关键】重叠部分按比例计算
        anchors.topMargin: -root.height * 0.015

        color: colFrame
        radius: height * 0.25 // 圆角按高度自适应
        Behavior on color { ColorAnimation { duration: 300 } }
    }
    MouseArea{
        anchors.fill: parent;
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor;
        onClicked: {
            root.pumpClicked();
        }
    }
}
