import QtQuick 2.12

Item {
    id: root

    // 默认建议比例：竖直矩形
    implicitWidth: 140
    implicitHeight: 260

    // 设备名称（供外部调用时修改）
    property string deviceName: "MBR 膜组件"

    // 主题色彩定义
    readonly property color colTank: "#263238"   // 罐体边框色
    readonly property color colWater: "#1565C0"  // 污水深蓝色
    readonly property color colMembrane: "#E3F2FD" // 膜丝纯净发白色
    readonly property color colPipe: "#78909C"   // 抽吸管/支架灰色

    // ====================================================
    // 1. MBR 反应池外壳
    // ====================================================
    Rectangle {
        id: tankShell
        width: parent.width
        height: parent.height * 0.85
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter

        color: "transparent"
        border.color: colTank
        border.width: Math.max(2, root.width * 0.03)
        radius: width * 0.08
        clip: true

        // ====================================================
        // 2. 内部水体 (Mixed Liquor)
        // ====================================================
        Rectangle {
            id: mixedLiquor
            width: parent.width
            height: parent.height * 0.85 // 水位占池体的 85%
            anchors.bottom: parent.bottom

            // 半透明水体，呈现淹没感
            opacity: 0.4
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.lighter(colWater, 1.2) }
                GradientStop { position: 1.0; color: colWater }
            }

            // 水面顶部的波浪装饰线
            Rectangle {
                width: parent.width
                height: Math.max(1, root.width * 0.015)
                color: Qt.lighter(colWater, 1.5)
                anchors.top: parent.top
            }
        }

        // ====================================================
        // 3. 顶部抽吸产水管 (Permeate Pipe)
        // ====================================================
        Rectangle {
            width: root.width * 0.12
            height: tankShell.height - mixedLiquor.height + root.height * 0.05
            anchors.bottom: membraneFrame.top
            anchors.horizontalCenter: parent.horizontalCenter
            color: colPipe
        }

        // ====================================================
        // 4. 膜组件主体 (Membrane Cassette)
        // ====================================================
        Item {
            id: membraneFrame
            width: parent.width * 0.65
            height: mixedLiquor.height * 0.8
            anchors.bottom: parent.bottom
            anchors.bottomMargin: mixedLiquor.height * 0.1
            anchors.horizontalCenter: parent.horizontalCenter

            // 顶部集水盒/横梁
            Rectangle {
                width: parent.width
                height: root.height * 0.04
                anchors.top: parent.top
                color: colPipe
                radius: 2
            }

            // 底部配重框/曝气管横梁
            Rectangle {
                width: parent.width
                height: root.height * 0.04
                anchors.bottom: parent.bottom
                color: colPipe
                radius: 2
            }

            // 垂直膜丝阵列 (Fibers)
            Row {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: root.height * 0.04
                anchors.bottomMargin: root.height * 0.04
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: parent.width * 0.15 // 膜丝间距

                Repeater {
                    model: 5 // 5组膜丝
                    Rectangle {
                        width: Math.max(2, root.width * 0.03) // 极细的膜丝
                        height: parent.height
                        color: colMembrane
                        opacity: 0.85
                    }
                }
            }

            // ====================================================
            // 5. 持续曝气气泡 (Aeration Bubbles - 灵魂特征)
            // ====================================================
            Item {
                anchors.fill: parent
                anchors.topMargin: root.height * 0.04

                Repeater {
                    model: 8 // 8个持续上升的气泡
                    Rectangle {
                        width: root.width * (0.03 + (index % 3) * 0.015)
                        height: width
                        radius: width / 2
                        color: "white"
                        opacity: 0.6

                        // 气泡分布在膜丝之间
                        x: parent.width * (0.1 + (index % 6) * 0.15)

                        // 气泡持续上升动画
                        NumberAnimation on y {
                            from: membraneFrame.height - root.height * 0.05
                            to: -root.height * 0.1
                            duration: 1500 + index * 300 // 速度错落有致
                            loops: Animation.Infinite
                        }
                    }
                }
            }
        }
    }

    // ====================================================
    // 6. 底部设备名称悬浮显示
    // ====================================================
    Text {
        anchors.top: tankShell.bottom
        anchors.topMargin: root.height * 0.04
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.deviceName
        color: "black" // 冷灰色字体
        font.pixelSize: root.height * 0.06
        font.bold: true
        font.letterSpacing: 1.5
    }
}
