import QtQuick 2.12

Item {
    id: root

    // 默认比例：竖直矩形
    implicitWidth: 120
    implicitHeight: 280

    // ── 核心状态属性 ────────────────────────────
    // 0 = 关闭 (Closed), 1 = 打开 (Open), 2 = 故障 (Fault)
    property int deviceState: 0
    property bool interactive: true
    property bool autoToggleState: true
    signal deviceClicked()
    property string deviceName: "UASB 厌氧塔"

    // ── 状态视觉映射 ──────────────────────────
    // UASB 是生物厌氧反应，开启通常用生机勃勃的水绿色/青绿色
    readonly property color activeColor: {
        if (deviceState === 1) return "#2ECC71"      // 打开: 活性青绿
        else if (deviceState === 2) return "#E74C3C" // 故障: 警示红
        else return "#607D8B"                        // 关闭: 沉寂灰
    }

    readonly property string stateText: {
        if (deviceState === 1) return "RUN"
        else if (deviceState === 2) return "FAULT"
        else return "STOP"
    }

    // ====================================================
    // 1. UASB 主罐体
    // ====================================================
    Rectangle {
        id: tankBody
        width: parent.width
        height: parent.height * 0.85
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#263238" // 深邃的罐体内部
        radius: width * 0.08
        border.color: Qt.darker(activeColor, 1.2)
        border.width: Math.max(2, root.width * 0.03)
        clip: true // 保证气泡不会跑出罐体
        Behavior on border.color { ColorAnimation { duration: 400 } }

        // ====================================================
        // 2. 底部污泥床 (Sludge Blanket)
        // ====================================================
        Rectangle {
            id: sludgeBed
            width: parent.width
            height: parent.height * 0.45 // 占罐体底部45%
            anchors.bottom: parent.bottom

            // 运行时呈现带透明度的活跃色，关闭时暗淡
            color: activeColor
            opacity: root.deviceState === 0 ? 0.15 : 0.4
            Behavior on color { ColorAnimation { duration: 400 } }
            Behavior on opacity { NumberAnimation { duration: 400 } }

            // 简单的水平波纹线代表污泥床分界面
            Rectangle {
                width: parent.width
                height: Math.max(1, root.width * 0.02)
                color: activeColor
                anchors.top: parent.top
            }
        }

        // ====================================================
        // 3. 动态沼气气泡 (仅运行时产生上流动画)
        // ====================================================
        Item {
            id: bubbleArea
            anchors.fill: parent
            anchors.bottomMargin: sludgeBed.height / 2 // 从污泥床中间产生
            anchors.topMargin: parent.height * 0.2 // 到达分离器下方消失

            Repeater {
                model: 5 // 5个气泡
                Rectangle {
                    // 气泡大小不同
                    width: root.width * (0.05 + index * 0.02)
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.color: activeColor
                    border.width: Math.max(1, root.width * 0.015)

                    // 随机水平位置
                    x: bubbleArea.width * (0.2 + (index % 3) * 0.25)

                    // 气泡动画逻辑
                    NumberAnimation on y {
                        from: bubbleArea.height
                        to: 0
                        duration: 1500 + index * 500 // 速度各异
                        loops: Animation.Infinite
                        running: root.deviceState === 1 // 仅开启时冒泡
                    }

                    // 开启时显示，关闭/故障时隐藏
                    opacity: root.deviceState === 1 ? (y / bubbleArea.height) : 0
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
            }
        }

        // ====================================================
        // 4. 极简抽象的 "三相分离器" (两个倒V型挡板)
        // ====================================================
        Row {
            anchors.top: parent.top
            anchors.topMargin: parent.height * 0.1
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.width * 0.1

            Repeater {
                model: 2 // 两个分离器锥体
                Item {
                    width: root.width * 0.35
                    height: width * 0.6

                    // 左侧挡板
                    Rectangle {
                        width: parent.width * 0.6
                        height: Math.max(2, root.width * 0.03)
                        color: activeColor
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        transformOrigin: Item.BottomLeft
                        rotation: -35 // 向上翘起
                        Behavior on color { ColorAnimation { duration: 400 } }
                    }
                    // 右侧挡板
                    Rectangle {
                        width: parent.width * 0.6
                        height: Math.max(2, root.width * 0.03)
                        color: activeColor
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        transformOrigin: Item.BottomRight
                        rotation: 35 // 向上翘起
                        Behavior on color { ColorAnimation { duration: 400 } }
                    }
                }
            }
        }
    }

    // ====================================================
    // 5. 底部状态指示牌与文本
    // ====================================================
    Rectangle {
        width: parent.width * 0.8
        height: root.height * 0.1
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.02
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#1E272C"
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
            font.letterSpacing: 2
            Behavior on color { ColorAnimation { duration: 400 } }
        }
    }

    // ====================================================
    // 6. 交互逻辑 (仅限 0 和 1 切换)
    // ====================================================
    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        onClicked: {
            root.deviceClicked()
            // 核心约束：仅当非故障状态（不等于2）时，才允许互相切换启停。
            if (root.autoToggleState && root.deviceState !== 2) {
                root.deviceState = (root.deviceState === 0) ? 1 : 0;
            } else if (root.autoToggleState) {
                console.log(root.deviceName + " 处于故障锁定状态！");
            }
        }

        // 点击轻微缩放反馈
        onPressed: root.scale = 0.95
        onReleased: root.scale = 1.0
    }
    Behavior on scale { NumberAnimation { duration: 100 } }

    // 悬浮设备名 (显示在控件最底部)
    Text {
        anchors.top: parent.bottom
        anchors.topMargin: root.height * 0.03
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.deviceName
        color: "black"
        font.pixelSize: root.height * 0.06
        font.bold: true
    }
}
