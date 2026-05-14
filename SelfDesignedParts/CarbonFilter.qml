import QtQuick 2.12

Item {
    id: root

    // 默认比例：竖直矩形
    implicitWidth: 100
    implicitHeight: 240

    // ── 核心状态属性 ────────────────────────────
    // 0 = 关闭 (Closed), 1 = 打开 (Open), 2 = 故障 (Fault)
    property int deviceState: 0

    // 外部文本属性
    property string deviceName: "活性炭吸附罐"

    // ── 状态视觉映射 ──────────────────────────
    // 状态主色调 (水层颜色、灯光颜色、边框发光)
    readonly property color activeColor: {
        if (deviceState === 1) return "#00BFFF"      // 打开: 清澈的水蓝色
        else if (deviceState === 2) return "#FF3D00" // 故障: 刺眼的红色
        else return "#546E7A"                        // 关闭: 暗灰色
    }

    // 状态文本
    readonly property string stateText: {
        if (deviceState === 1) return "OPEN"
        else if (deviceState === 2) return "FAULT"
        else return "CLOSED"
    }

    // ====================================================
    // 1. 顶部和底部进出水管道
    // ====================================================
    Rectangle {
        width: parent.width * 0.4
        height: parent.height * 0.05
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#37474F"
        border.color: "#263238"
        border.width: 1
    }
    Rectangle {
        width: parent.width * 0.4
        height: parent.height * 0.05
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#37474F"
        border.color: "#263238"
        border.width: 1
    }

    // ====================================================
    // 2. 罐体外壳主体
    // ====================================================
    Rectangle {
        id: tankBody
        width: parent.width
        height: parent.height * 0.9
        anchors.centerIn: parent
        color: "#2E363A" // 工业深灰金属色
        radius: width * 0.1 // 矩形略带硬朗的圆角
        border.color: Qt.darker(activeColor, 1.5)
        border.width: Math.max(2, root.width * 0.03)
        Behavior on border.color { ColorAnimation { duration: 400 } }

        // ====================================================
        // 3. 内部可视窗 & 碳层特征 (核心设计)
        // ====================================================
        Rectangle {
            id: innerWindow
            width: parent.width * 0.75
            height: parent.height * 0.75
            anchors.top: parent.top
            anchors.topMargin: parent.height * 0.06
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#111111" // 极暗的背景，代表罐内黑暗环境
            radius: width * 0.05
            clip: true // 裁切内部元素
            border.color: "#1A1A1A"
            border.width: 2

            // (A) 底部：模拟活性炭颗粒床 (深黑/深灰的方格堆叠)
            Grid {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                height: parent.height * 0.65 // 碳床占 65% 高度
                columns: 5

                // 动态计算每个小方块的大小，保证填满
                property real cellSize: width / columns

                Repeater {
                    // 生成填满 Grid 的小方块
                    model: Math.ceil((parent.width / parent.cellSize) * (parent.height / parent.cellSize))
                    Rectangle {
                        width: parent.cellSize
                        height: width
                        // 利用取余制造深浅交错的“碳颗粒”质感
                        color: (index % 3 === 0) ? "#0A0A0A" : ((index % 2 === 0) ? "#1C1C1C" : "#222222")
                        border.color: "#111111"
                        border.width: 1
                    }
                }
            }

            // (B) 上方/全局：浸润的水层 (颜色随状态改变)
            Rectangle {
                width: parent.width
                height: parent.height
                anchors.bottom: parent.bottom
                // 如果打开，颜色呈蓝色半透明；故障呈红色半透明；关闭则基本透明
                color: activeColor
                opacity: (root.deviceState === 0) ? 0.1 : 0.4
                Behavior on color { ColorAnimation { duration: 400 } }
                Behavior on opacity { NumberAnimation { duration: 400 } }
            }
        }

        // ====================================================
        // 4. 底部状态指示牌
        // ====================================================
        Rectangle {
            width: parent.width * 0.8
            height: parent.height * 0.12
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.03
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#1E2427"
            radius: height * 0.2
            border.color: activeColor
            border.width: Math.max(1, root.width * 0.015)
            Behavior on border.color { ColorAnimation { duration: 400 } }

            // 状态文字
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
    }

    // ====================================================
    // 5. 点击控制交互
    // ====================================================
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        onClicked: {
            // 【核心逻辑】：如果当前是故障状态(2)，则点击不生效，必须等待系统后端解除故障。
            // 只有在 0(关闭) 和 1(打开) 之间才能手动切换。
            if (root.deviceState !== 2) {
                root.deviceState = (root.deviceState === 0) ? 1 : 0;
            } else {
                console.log("设备处于故障状态，无法手动开启！");
            }
        }

        // 点击时的下压动画反馈
        onPressed: root.scale = 0.96
        onReleased: root.scale = 1.0
    }
    Behavior on scale { NumberAnimation { duration: 100 } }

    // 悬浮显示的设备名称
    Text {
        anchors.right : parent.left

//        anchors.topMargin: 8
//        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        text: root.deviceName
        color: "black"
        font.pixelSize: root.height * 0.07
        font.bold: true
    }
}
