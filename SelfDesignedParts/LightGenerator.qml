import QtQuick 2.12

Item {
    id: root

    // 默认比例：竖直矩形
    implicitWidth: 120
    implicitHeight: 280

    // ── 核心属性 ────────────────────────────
    // 0 = 关闭 (Closed), 1 = 打开 (Open), 2 = 故障 (Fault)
    property int deviceState: 0
    property string deviceName: "光催化反应器"

    // ── 状态颜色定义 ──────────────────────────
    // 紫外线标志性的霓虹紫、沉寂灰、警示红
    readonly property color colOn: "#B388FF"    // 紫外光紫
    readonly property color colOff: "#546E7A"   // 停机灰
    readonly property color colFault: "#FF1744" // 故障红

    readonly property color activeColor: {
        if (deviceState === 1) return colOn;
        if (deviceState === 2) return colFault;
        return colOff;
    }

    readonly property string stateText: {
        if (deviceState === 1) return "ON"
        if (deviceState === 2) return "FAULT"
        return "OFF"
    }

    // ====================================================
    // 1. 反应器主体外壳
    // ====================================================
    Rectangle {
        id: tankBody
        width: parent.width
        height: parent.height * 0.85
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter

        color: "#1A2024" // 内部黑暗环境（更显光束）
        radius: width * 0.08
        border.color: activeColor
        border.width: Math.max(2, root.width * 0.03)
        clip: true // 限制内部光束不溢出
        Behavior on border.color { ColorAnimation { duration: 400 } }

        // ====================================================
        // 2. 底部光催化剂网格床 (TiO2 Catalyst Bed)
        // ====================================================
        Grid {
            id: catalystBed
            width: parent.width
            height: parent.height * 0.35 // 占底部的 35%
            anchors.bottom: parent.bottom
            columns: 4

            // 动态计算网格大小
            property real cellSize: width / columns

            Repeater {
                model: Math.ceil((parent.width / parent.cellSize) * (parent.height / parent.cellSize))
                Rectangle {
                    width: parent.cellSize
                    height: width * 0.8 // 扁平的网格感
                    color: "transparent"
                    border.color: activeColor
                    border.width: 1
                    opacity: root.deviceState === 1 ? 0.8 : 0.3 // 开启时被点亮
                    Behavior on border.color { ColorAnimation { duration: 400 } }
                    Behavior on opacity { NumberAnimation { duration: 400 } }
                }
            }
        }

        // ====================================================
        // 3. 紫外线光束照射 (核心动画特征)
        // ====================================================
        Row {
            id: uvBeams
            anchors.top: topLampMount.bottom
            anchors.bottom: parent.bottom // 光束直达底部
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.width * 0.12 // 光束间距

            Repeater {
                model: 3 // 3道紫外光束
                Rectangle {
                    width: root.width * 0.18
                    height: parent.height

                    // 仅在打开(1)状态时显示光束
                    opacity: root.deviceState === 1 ? 0.85 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 600 } } // 光束平滑亮起/熄灭

                    // 光束渐变效果：上端极亮，向下渐渐消散
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0;
                            color: Qt.rgba(colOn.r, colOn.g, colOn.b, 0.9)
                        }
                        GradientStop {
                            position: 0.7;
                            color: Qt.rgba(colOn.r, colOn.g, colOn.b, 0.2)
                        }
                        GradientStop {
                            position: 1.0;
                            color: Qt.rgba(colOn.r, colOn.g, colOn.b, 0.0) // 底部完全透明
                        }
                    }
                }
            }
        }

        // ====================================================
        // 4. 顶部紫外线灯座 (UV Lamp Mounts)
        // ====================================================
        Rectangle {
            id: topLampMount
            width: parent.width
            height: parent.height * 0.15
            anchors.top: parent.top
            color: "#263238"
            border.color: activeColor
            border.width: Math.max(1, root.width * 0.015)
            Behavior on border.color { ColorAnimation { duration: 400 } }

            // 灯管发射口
            Row {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.width * 0.12

                Repeater {
                    model: 3
                    Rectangle {
                        width: root.width * 0.18
                        height: parent.height * 0.3
                        color: activeColor
                        radius: width / 2
                        Behavior on color { ColorAnimation { duration: 400 } }
                    }
                }
            }
        }
    }

    // ====================================================
    // 5. 状态标签
    // ====================================================
    Rectangle {
        width: parent.width * 0.6
        height: root.height * 0.08
        anchors.bottom: tankBody.bottom
        anchors.bottomMargin: root.height * 0.04
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#1E2427"
        radius: height * 0.2
        border.color: activeColor
        border.width: 1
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
    // 6. 点击控制交互 (受限逻辑)
    // ====================================================
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        onClicked: {
            // 点击仅控制 打开(1) 和 关闭(0)。如果故障(2)则不响应点击。
            if (root.deviceState !== 2) {
                root.deviceState = (root.deviceState === 0) ? 1 : 0;
            } else {
                console.log(root.deviceName + " 处于故障锁定状态！");
            }
        }

        // 点击轻微缩放视觉反馈
        onPressed: root.scale = 0.95
        onReleased: root.scale = 1.0
    }
    Behavior on scale { NumberAnimation { duration: 100 } }

    // ====================================================
    // 7. 悬浮设备名称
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
