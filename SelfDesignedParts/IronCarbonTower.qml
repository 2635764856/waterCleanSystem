import QtQuick 2.12

Item {
    id: root

    // 默认比例：竖直矩形
    implicitWidth: 110
    implicitHeight: 260

    // ── 核心属性 ────────────────────────────
    // 0 = 关闭 (Closed), 1 = 打开 (Open), 2 = 故障 (Fault)
    property int deviceState: 0
    property string deviceName: "铁碳微电解塔"
    property bool interactive: true
    property bool autoToggleState: true
    signal deviceClicked()

    // ── 状态颜色定义 ──────────────────────────
    // 铁碳微电解的特征色是“铁锈橙/氧化铁色”
    readonly property color colOn: "#E67E22"    // 运行：铁锈橙
    readonly property color colOff: "#546E7A"   // 停机：金属灰
    readonly property color colFault: "#FF1744" // 故障：警示红

    readonly property color activeColor: {
        if (deviceState === 1) return colOn;
        if (deviceState === 2) return colFault;
        return colOff;
    }

    readonly property string stateText: {
        if (deviceState === 1) return "RUN"
        if (deviceState === 2) return "FAULT"
        return "STOP"
    }

    // ====================================================
    // 1. 塔体外壳
    // ====================================================
    Rectangle {
        id: tankBody
        width: parent.width
        height: parent.height * 0.85
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter

        color: "#1E2427" // 深灰色罐体
        radius: width * 0.08
        border.color: activeColor
        border.width: Math.max(2, root.width * 0.03)
        clip: true
        Behavior on border.color { ColorAnimation { duration: 400 } }

        // ====================================================
        // 2. 铁碳混合填料床 (Iron-Carbon Packed Bed)
        // ====================================================
        Grid {
            id: packedBed
            width: parent.width * 0.96
            height: parent.height * 0.45 // 填料占底部的 45%
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.max(2, root.width * 0.02)
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 5 // 5列小颗粒

            property real cellSize: width / columns

            Repeater {
                model: Math.ceil((parent.width / packedBed.cellSize) * (packedBed.height / packedBed.cellSize))

                // 圆形颗粒模拟填料
                Rectangle {
                    width: packedBed.cellSize * 0.9 // 留出一点缝隙
                    height: width
                    radius: width / 2

                    // 核心特征：交错显示碳颗粒(黑色)和铁颗粒(随状态变色的金属色)
                    color: {
                        if (index % 2 === 0) {
                            return "#111111" // 碳颗粒：极暗黑色
                        } else {
                            // 铁颗粒：关闭时呈灰色，打开时氧化成铁锈色
                            return root.deviceState === 1 ? Qt.darker(colOn, 1.2) : "#78909C"
                        }
                    }
                    Behavior on color { ColorAnimation { duration: 500 } }
                }
            }
        }

        // ====================================================
        // 3. 上部水体与微电解气泡
        // ====================================================
        Item {
            id: reactionZone
            width: parent.width
            height: parent.height - packedBed.height
            anchors.top: parent.top

            // 水体浸润层
            Rectangle {
                anchors.fill: parent
                // 开启时呈现淡淡的铁锈色水体，停机时透明
                color: activeColor
                opacity: root.deviceState === 1 ? 0.3 : 0.05
                Behavior on opacity { NumberAnimation { duration: 500 } }
                Behavior on color { ColorAnimation { duration: 500 } }
            }

            // 微电解产生的气泡 (动画)
            Repeater {
                model: 6
                Rectangle {
                    width: root.width * 0.04
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.color: colOn
                    border.width: 1

                    x: reactionZone.width * (0.15 + (index % 5) * 0.15)

                    // 气泡上升动画
                    NumberAnimation on y {
                        from: reactionZone.height
                        to: 0
                        duration: 1000 + index * 400
                        loops: Animation.Infinite
                        running: root.deviceState === 1 // 只有打开时才有气泡
                    }

                    // 只有打开状态且在水区内才显示气泡
                    opacity: root.deviceState === 1 ? (y / reactionZone.height) : 0
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
            }
        }
    }

    // ====================================================
    // 4. 状态指示牌
    // ====================================================
    Rectangle {
        width: parent.width * 0.7
        height: root.height * 0.08
        anchors.bottom: tankBody.bottom
        anchors.bottomMargin: root.height * 0.03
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
            font.pixelSize: parent.height * 0.6
            font.bold: true
            font.letterSpacing: 1.5
            Behavior on color { ColorAnimation { duration: 400 } }
        }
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
            if (root.autoToggleState && root.deviceState !== 2) {
                root.deviceState = (root.deviceState === 0) ? 1 : 0;
            } else if (root.autoToggleState) {
                console.log(root.deviceName + " 设备故障，等待系统复位！");
            }
        }

        // 轻微缩放的点击质感
        onPressed: root.scale = 0.96
        onReleased: root.scale = 1.0
    }
    Behavior on scale { NumberAnimation { duration: 100 } }

    // ====================================================
    // 6. 悬浮设备名称
    // ====================================================
    Text {
        anchors.top: tankBody.bottom
        anchors.topMargin: root.height * 0.03
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.deviceName
        color: "black"
        font.pixelSize: root.height * 0.06
        font.bold: true
    }
}
