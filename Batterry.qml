import QtQuick 2.12

Item {
    id: root

    // 默认比例：稍宽的矩形或正方形
    implicitWidth: 140
    implicitHeight: 160

    // ── 核心属性 ────────────────────────────
    // 0 = 关闭 (Closed), 1 = 打开 (Open), 2 = 故障 (Fault)
    property int deviceState: 0
    property string deviceName: "电源"

    // ── 状态颜色定义 ──────────────────────────
    // 电源开启标志性的能量青蓝、停机灰、警示红
    readonly property color colOn: "#00E5FF"    // 运行：高科技能量青
    readonly property color colOff: "#546E7A"   // 停机：冷灰色
    readonly property color colFault: "#FF1744" // 故障：危险红

    readonly property color activeColor: {
        if (deviceState === 1) return colOn;
        if (deviceState === 2) return colFault;
        return colOff;
    }

    readonly property string stateText: {
        if (deviceState === 1) return "POWER ON"
        if (deviceState === 2) return "FAULT"
        return "POWER OFF"
    }

    // ====================================================
    // 1. 工业外壳主体
    // ====================================================
    Rectangle {
        id: casing
        width: parent.width
        height: parent.height * 0.85
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter

        color: "#1E272C" // 深色金属质感
        radius: width * 0.08
        border.color: Qt.darker(activeColor, 1.5)
        border.width: Math.max(2, root.width * 0.03)
        clip: true
        Behavior on border.color { ColorAnimation { duration: 400 } }

        // ====================================================
        // 2. 顶部散热格栅 (Vents)
        // ====================================================
        Row {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: parent.height * 0.08
            spacing: root.width * 0.05

            Repeater {
                model: 6
                Rectangle {
                    width: root.width * 0.05
                    height: casing.height * 0.12
                    color: "#111111" // 镂空的暗部
                    radius: width / 2
                }
            }
        }

        // ====================================================
        // 3. 核心标识：通用电源符号 (⏻)
        // ====================================================
        Item {
            id: powerSymbol
            width: parent.width * 0.45
            height: width
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -parent.height * 0.05

            // (A) 外圈圆弧
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.color: activeColor
                border.width: root.width * 0.04
                Behavior on border.color { ColorAnimation { duration: 400 } }
            }

            // (B) 顶部切口遮罩 (用于打断完整的圆，形成 C 形)
            Rectangle {
                width: parent.width * 0.4
                height: parent.height * 0.3
                anchors.top: parent.top
                anchors.topMargin: -root.width * 0.02
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#1E272C" // 颜色与 casing 背景色一致
            }

            // (C) 垂直电源线 (插入圆弧缺口中)
            Rectangle {
                width: root.width * 0.04
                height: parent.height * 0.45
                anchors.top: parent.top
                anchors.topMargin: -parent.height * 0.1
                anchors.horizontalCenter: parent.horizontalCenter
                color: activeColor
                radius: width / 2
                Behavior on color { ColorAnimation { duration: 400 } }
            }

            // (D) 能量呼吸辉光效果 (仅打开时生效)
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 1.5
                height: width
                radius: width / 2
                color: colOn

                // 呼吸动画
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: root.deviceState === 1
                    NumberAnimation { from: 0.0; to: 0.25; duration: 1000; easing.type: Easing.InOutQuad }
                    NumberAnimation { from: 0.25; to: 0.0; duration: 1000; easing.type: Easing.InOutQuad }
                }

                // 停机和故障时辉光彻底消失
                opacity: 0
            }
        }

        // ====================================================
        // 4. 底部状态指示条
        // ====================================================
        Rectangle {
            width: parent.width * 0.8
            height: parent.height * 0.15
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.08
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#151A1D"
            radius: height * 0.2
            border.color: activeColor
            border.width: Math.max(1, root.width * 0.015)
            Behavior on border.color { ColorAnimation { duration: 400 } }

            Text {
                anchors.centerIn: parent
                text: root.stateText
                color: activeColor
                font.pixelSize: parent.height * 0.55
                font.bold: true
                font.letterSpacing: 1.5
                Behavior on color { ColorAnimation { duration: 400 } }
            }
        }
    }

    // ====================================================
    // 5. 点击控制交互 (受保护逻辑)
    // ====================================================
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        onClicked: {
            // 点击仅在 关闭(0) 和 打开(1) 之间切换。故障(2)不可点击更改。
            if (root.deviceState !== 2) {
                root.deviceState = (root.deviceState === 0) ? 1 : 0;
            } else {
                console.log(root.deviceName + " 电源处于故障锁定状态，请先排除故障！");
            }
        }

        // 轻微缩放的按键反馈质感
        onPressed: root.scale = 0.95
        onReleased: root.scale = 1.0
    }
    Behavior on scale { NumberAnimation { duration: 100 } }

    // ====================================================
    // 6. 悬浮设备名称
    // ====================================================
    Text {
        anchors.top: casing.bottom
        anchors.topMargin: root.height * 0.04
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.deviceName
        color: "black"
        font.pixelSize: root.height * 0.3
        font.bold: true
    }
}
