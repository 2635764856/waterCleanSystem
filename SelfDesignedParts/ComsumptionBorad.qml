import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtGraphicalEffects 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】
    // ==========================================
    // 能耗数据
    property real powerUsage: 12540.5    // 今日耗电量 (kWh)
    property real powerPrice: 0.65       // 电价 (元/度)，可由后端统一下发

    // 药耗数据模型 (支持动态增删，max代表今日预计/预算消耗量上限，用于进度条展示)
    property var chemicals: [
        { name: "PAC (聚合氯化铝)", val: 320.5, max: 500.0, unit: "kg", color: "#00E5FF" },
        { name: "PAM (聚丙烯酰胺)", val: 45.2,  max: 100.0, unit: "kg", color: "#B388FF" },
        { name: "复合碳源",         val: 850.0, max: 1000.0, unit: "L", color: "#00FF9D" }
    ]
    // ==========================================

    Layout.fillWidth: true
    implicitHeight: 200
    color: "#1A222C"
    radius: 8
    border.color: "#2D3A4B"
    border.width: 1

    layer.enabled: true
    layer.effect: DropShadow {
        transparentBorder: true
        color: "#40000000"
        radius: 8
        samples: 17
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 30

        // ==========================================
        // 1. 左侧：能耗区 (耗电量)
        // ==========================================
        ColumnLayout {
            Layout.preferredWidth: 250
            Layout.fillHeight: true
            spacing: 10

            // 标题
            RowLayout {
                spacing: 8
                Text { text: "⚡"; font.pixelSize: 18 } // 简单使用emoji图标替代外部图片
                Text {
                    text: "全厂今日耗电"
                    color: "#FFFFFF"
                    font.pixelSize: 18
                    font.bold: true
                    font.family: "Microsoft YaHei"
                }
            }

            Item { Layout.fillHeight: true } // 弹簧顶住

            // 耗电数字
            RowLayout {
                           // 删除错误的 alignments 属性
                           spacing: 5

                           Text {
                               // 关键修改：将对齐属性加在子元素上
                               Layout.alignment: Qt.AlignBottom

                               text: root.powerUsage.toFixed(1)
                               color: "#FADB14" // 闪电黄
                               font.pixelSize: 42
                               font.bold: true
                               font.family: "Arial"
                               layer.enabled: true
                               layer.effect: Glow {
                                   color: "#40FADB14"
                                   radius: 5; samples: 10
                               }
                           }

                           Text {
                               // 关键修改：将对齐属性加在子元素上
                               Layout.alignment: Qt.AlignBottom

                               text: "kWh"
                               color: "#8A94A5"
                               font.pixelSize: 16
                               font.bold: true
                               Layout.bottomMargin: 8 // 微调边距，让小字体和前方的数字视觉底部对齐
                           }
                       }

            // 成本换算 (直击痛点：运行成本)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 30
                color: "#232D3B"
                radius: 4

                Text {
                    anchors.centerIn: parent
                    text: "约合电费: ¥ " + (root.powerUsage * root.powerPrice).toFixed(2)
                    color: "#D4B106"
                    font.pixelSize: 14
                    font.family: "Microsoft YaHei"
                }
            }

            Item { Layout.fillHeight: true } // 弹簧
        }

        // ==========================================
        // 2. 中间分割线
        // ==========================================
        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: "#2D3A4B"
        }

        // ==========================================
        // 3. 右侧：核心药耗区
        // ==========================================
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 15

            // 标题
            RowLayout {
                spacing: 8
                Text { text: "🧪"; font.pixelSize: 18 }
                Text {
                    text: "核心药剂消耗量"
                    color: "#FFFFFF"
                    font.pixelSize: 18
                    font.bold: true
                    font.family: "Microsoft YaHei"
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "进度条为较历史日均消耗比例"
                    color: "#606D80"
                    font.pixelSize: 12
                }
            }

            // 药耗列表 (Repeater 生成)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12

                Repeater {
                    model: root.chemicals ? root.chemicals.length : 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 15
                        readonly property var chemicalData: root.chemicals && root.chemicals[index]
                                                           ? root.chemicals[index]
                                                           : ({ name: "", val: 0.0, max: 1.0, unit: "", color: "#00E5FF" })

                        // 药剂名称
                        Text {
                            text: chemicalData.name
                            color: "#8A94A5"
                            font.pixelSize: 14
                            font.bold: true
                            font.family: "Microsoft YaHei"
                            Layout.preferredWidth: 140
                        }

                        // 自定义水平进度条
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 16

                            // 进度条背景轨道
                            Rectangle {
                                anchors.fill: parent
                                color: "#232D3B"
                                radius: 8
                            }

                            // 进度条填充 (带有动画效果)
                            Rectangle {
                                id: fillRect
                                height: parent.height
                                radius: 8
                                color: chemicalData.color

                                // 计算宽度占比 (防止除以0或越界)
                                property real targetWidth: parent.width * Math.min(chemicalData.val / Math.max(chemicalData.max, 1), 1.0)

                                // 直接绑定目标宽度，避免每次数据刷新重新从0开始
                                width: targetWidth
                                Behavior on width {
                                    NumberAnimation { duration: 1000; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        // 具体数值显示
                        Text {
                            text: chemicalData.val.toFixed(1) + " " + chemicalData.unit
                            color: "#FFFFFF"
                            font.pixelSize: 16
                            font.bold: true
                            font.family: "Arial"
                            Layout.preferredWidth: 80
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }
            Item { Layout.fillHeight: true } // 占位弹簧
        }
    }
}
