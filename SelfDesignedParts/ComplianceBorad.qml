import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtGraphicalEffects 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】 - C++端传入 QVariantList 即可自动渲染
    // 数据结构示例：[{name: "COD", inVal: 2500, outVal: 45, limit: 50, unit: "mg/L"}, ...]
    // ==========================================
    property var waterParams: [
        { name: "COD", inVal: 2850.0, outVal: 42.5, limit: 50.0, unit: "mg/L" },
        { name: "氨氮 (NH3-N)", inVal: 820.0, outVal: 18.5, limit: 15.0, unit: "mg/L" }, // 这个作为超标测试用
        { name: "总氮 (TN)", inVal: 950.0, outVal: 28.0, limit: 40.0, unit: "mg/L" },
        { name: "电导率", inVal: 15000, outVal: 2100, limit: 3000, unit: "μS/cm" }
    ]
    readonly property real nameColumnWidth: 120
    readonly property real statusColumnWidth: 80
    readonly property real contentHorizontalMargins: 30
    readonly property real availableMetricWidth: Math.max(
                                                    300,
                                                    width - 40 - contentHorizontalMargins
                                                    - nameColumnWidth - statusColumnWidth)
    readonly property real metricColumnWidth: availableMetricWidth / 3
    // ==========================================

    Layout.fillWidth: true
    implicitHeight: 280   // 根据4个核心指标自适应
    color: "#1A222C"
    radius: 8
    border.color: "#2D3A4B"
    border.width: 1

    // 面板阴影
    layer.enabled: true
    layer.effect: DropShadow {
        transparentBorder: true
        color: "#40000000"
        radius: 8
        samples: 17
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 15

        // --- 1. 标题区 ---
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                width: 4; height: 18
                color: "#00E5FF" // 科技蓝小光条
                radius: 2
            }
            Text {
                text: "环保合规实时监控"
                color: "#FFFFFF"
                font.pixelSize: 18
                font.bold: true
                font.family: "Microsoft YaHei"
            }
            Item { Layout.fillWidth: true } // 弹簧，把右侧顶过去

            Text {
                text: "数据刷新时间: " + Qt.formatDateTime(new Date(), "hh:mm:ss")
                color: "#8A94A5"
                font.pixelSize: 12
                font.family: "Arial"

                // 定时更新时间
                Timer {
                    interval: 1000; running: true; repeat: true
                    onTriggered: parent.text = "数据刷新时间: " + Qt.formatDateTime(new Date(), "hh:mm:ss")
                }
            }
        }

        // --- 2. 表头区 ---
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            color: "#232D3B"
            radius: 4

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15; anchors.rightMargin: 15

                Text {
                    text: "监测指标"
                    color: "#8A94A5"
                    font.bold: true
                    font.pixelSize: 14
                    Layout.preferredWidth: root.nameColumnWidth
                    Layout.minimumWidth: root.nameColumnWidth
                }
                Text {
                    text: "进水水质"
                    color: "#8A94A5"
                    font.bold: true
                    font.pixelSize: 14
                    Layout.preferredWidth: root.metricColumnWidth
                    Layout.minimumWidth: root.metricColumnWidth
                }
                Text {
                    text: "出水水质"
                    color: "#8A94A5"
                    font.bold: true
                    font.pixelSize: 14
                    Layout.preferredWidth: root.metricColumnWidth
                    Layout.minimumWidth: root.metricColumnWidth
                }
                Text {
                    text: "排放标准"
                    color: "#8A94A5"
                    font.bold: true
                    font.pixelSize: 14
                    Layout.preferredWidth: root.metricColumnWidth
                    Layout.minimumWidth: root.metricColumnWidth
                }
                Text {
                    text: "合规状态"
                    color: "#8A94A5"
                    font.bold: true
                    font.pixelSize: 14
                    Layout.preferredWidth: root.statusColumnWidth
                    Layout.minimumWidth: root.statusColumnWidth
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        // --- 3. 数据列表区 (使用 Repeater 动态生成) ---
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: root.waterParams

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 45
                    color: "transparent"

                    // 底部虚线分割线
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: "#2D3A4B"
                    }

                    // 判断是否超标 (出水 > 排放标准)
                    property bool isWarning: modelData.outVal > modelData.limit

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 15; anchors.rightMargin: 15

                        // 指标名称 + 单位
                        ColumnLayout {
                            Layout.preferredWidth: root.nameColumnWidth
                            Layout.minimumWidth: root.nameColumnWidth
                            spacing: 2
                            Text { text: modelData.name; color: "#FFFFFF"; font.pixelSize: 15; font.bold: true; font.family: "Microsoft YaHei" }
                            Text { text: modelData.unit; color: "#606D80"; font.pixelSize: 11; font.family: "Arial" }
                        }

                        // 进水水质 (一般没上限要求，用灰色或暗黄色显示)
                        Text {
                            text: modelData.inVal.toFixed(1)
                            color: "#D4B106" // 工业黄
                            font.pixelSize: 18; font.bold: true; font.family: "Arial"
                            Layout.preferredWidth: root.metricColumnWidth
                            Layout.minimumWidth: root.metricColumnWidth
                        }

                        // 出水水质 (核心：超标变红，达标绿色)
                        Text {
                            text: modelData.outVal.toFixed(1)
                            color: isWarning ? "#FF4D4D" : "#00FF9D"
                            font.pixelSize: 20; font.bold: true; font.family: "Arial"
                            Layout.preferredWidth: root.metricColumnWidth
                            Layout.minimumWidth: root.metricColumnWidth

                            // 超标时的文字发光效果
                            layer.enabled: isWarning
                            layer.effect: Glow {
                                color: "#40FF4D4D"
                                radius: 5; samples: 10
                            }
                        }

                        // 排放标准极限值
                        Text {
                            text: "≤ " + modelData.limit.toFixed(1)
                            color: "#8A94A5"
                            font.pixelSize: 16; font.family: "Arial"
                            Layout.preferredWidth: root.metricColumnWidth
                            Layout.minimumWidth: root.metricColumnWidth
                        }

                        // 合规状态指示灯
                        Item {
                            Layout.preferredWidth: root.statusColumnWidth
                            Layout.minimumWidth: root.statusColumnWidth
                            Layout.fillHeight: true

                            Rectangle {
                                anchors.centerIn: parent
                                width: 65; height: 26
                                radius: 13
                                // 达标为半透明绿，超标为实心红
                                color: isWarning ? "#FF4D4D" : "#1A3B32"
                                border.color: isWarning ? "#FF0000" : "#00FF9D"
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: isWarning ? "超标!" : "达标"
                                    color: isWarning ? "#FFFFFF" : "#00FF9D"
                                    font.pixelSize: 13
                                    font.bold: true
                                    font.family: "Microsoft YaHei"
                                }

                                // 【核心动画】：超标时的红灯呼吸闪烁效果
                                SequentialAnimation on opacity {
                                    running: isWarning
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 0.3; duration: 600; easing.type: Easing.InOutQuad }
                                    NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutQuad }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 占位弹簧，防止高度拉伸时变形
        Item { Layout.fillHeight: true }
    }
}
