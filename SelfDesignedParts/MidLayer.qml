import QtQuick 2.12

Item {
    id: root

    // 默认比例：竖直矩形
    implicitWidth: 80
    implicitHeight: 220

    // ── 核心属性 ────────────────────────────
    // 设备状态: 0=停机, 1=运行, 2=反洗, 3=故障
    property int deviceState: 0
    property string deviceName: "滤膜组件"
    property bool interactive: true
    property bool autoToggleState: true
    signal deviceClicked()

    // ── 状态颜色映射 ──────────────────────────
    readonly property color stateColor: {
        switch(deviceState) {
            case 0: return "#546E7A" // 停机: 铁灰
            case 1: return "#00E5FF" // 运行: 荧光青蓝 (纯净水质感)
            case 2: return "#FFB300" // 反洗: 警示黄
            case 3: return "#FF1744" // 故障: 霓虹红
            default: return "#546E7A"
        }
    }

    readonly property string stateText: {
        switch(deviceState) {
            case 0: return "STOP"
            case 1: return "RUN"
            case 2: return "WASH"
            case 3: return "ERR"
            default: return "UNK"
        }
    }

    // ====================================================
    // 组件结构
    // ====================================================

    // 1. 进出水管 (顶部和底部的小突起)
    Rectangle {
        width: parent.width * 0.3
        height: parent.height * 0.05
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#37474F"
    }
    Rectangle {
        width: parent.width * 0.3
        height: parent.height * 0.05
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#37474F"
    }

    // 2. 顶部和底部法兰盖 (Flange Caps)
    Rectangle {
        id: topCap
        width: parent.width
        height: parent.height * 0.08
        anchors.top: parent.top
        anchors.topMargin: parent.height * 0.04
        color: "#263238"
        radius: height * 0.2
        border.color: "#455A64"
        border.width: root.width * 0.02
    }

    Rectangle {
        id: bottomCap
        width: parent.width
        height: parent.height * 0.08
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.04
        color: "#263238"
        radius: height * 0.2
        border.color: "#455A64"
        border.width: root.width * 0.02
    }

    // 3. 主体柱身 (Main Cylinder)
    Rectangle {
        id: mainBody
        width: parent.width * 0.86
        anchors.top: topCap.bottom
        anchors.bottom: bottomCap.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#1E272C" // 深邃的工业黑灰
        border.color: "#37474F"
        border.width: root.width * 0.03

        // --- 核心特征：内部可视窗与滤芯 ---
        Rectangle {
            id: innerWindow
            width: parent.width * 0.65
            height: parent.height * 0.85
            anchors.centerIn: parent
            radius: width * 0.1

            // 窗口背景色随状态变化
            color: Qt.darker(root.stateColor, 2.5)
            border.color: root.stateColor
            border.width: root.width * 0.02
            Behavior on color { ColorAnimation { duration: 300 } }
            Behavior on border.color { ColorAnimation { duration: 300 } }

            // 内部垂直滤芯/膜丝阵列 (突出水处理特征)
            Row {
                anchors.centerIn: parent
                spacing: parent.width * 0.15
                height: parent.height * 0.9

                Repeater {
                    model: 4
                    Rectangle {
                        width: innerWindow.width * 0.08
                        height: parent.height
                        radius: width / 2
                        // 滤丝颜色随状态发光
                        color: root.stateColor
                        opacity: 0.8
                        Behavior on color { ColorAnimation { duration: 300 } }
                    }
                }
            }

            // 玻璃反光高光效果 (增加立体感)
            Rectangle {
                width: parent.width * 0.2
                height: parent.height * 0.9
                anchors.left: parent.left
                anchors.leftMargin: parent.width * 0.1
                anchors.verticalCenter: parent.verticalCenter
                color: "#ffffff"
                opacity: 0.1
                radius: width / 2
            }
        }

        // --- 状态铭牌 ---
        Rectangle {
            width: parent.width * 0.8
            height: root.height * 0.08
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.height * 0.02
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#263238"
            border.color: root.stateColor
            border.width: Math.max(1, root.width * 0.015)
            radius: height * 0.2
            Behavior on border.color { ColorAnimation { duration: 300 } }

            Text {
                anchors.centerIn: parent
                text: root.stateText
                color: root.stateColor
                font.bold: true
                font.pixelSize: parent.height * 0.6
                Behavior on color { ColorAnimation { duration: 300 } }
            }
        }
    }

    // ====================================================
    // 交互控制
    // ====================================================
    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        // 点击切换状态 0 -> 1 -> 2 -> 3 -> 0
        onClicked: {
            root.deviceClicked()
            if (root.autoToggleState) {
                root.deviceState = !root.deviceState;
            }
        }

        // 点击时的视觉缩放反馈
        onPressed: root.scale = 0.95
        onReleased: root.scale = 1.0
    }

    // 整体平滑缩放动画
    Behavior on scale { NumberAnimation { duration: 100 } }

    // 底部设备名称 (悬浮显示)
    Text {
//        anchors.top: parent.bottom
        anchors.topMargin: root.height * 0.05
//        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.left
        text: root.deviceName
        color: "black"
        font.pixelSize: root.height * 0.08
        font.bold: true
    }
}
