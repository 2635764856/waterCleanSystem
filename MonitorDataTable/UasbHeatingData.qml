import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】
    // ==========================================
    property real heaterOutletTemp: 35.5
    property real uasbInternalTemp: 35.2
    property real uasbPH: 7.1
    property real biogasFlow: 12.5
    property real biogasPressure: 2.8

    readonly property bool isTempStable: uasbInternalTemp >= 33.0 && uasbInternalTemp <= 37.0

    Layout.fillWidth: true
    Layout.fillHeight: true
    color: "#FFFFFF"
    radius: 8
    border.color: "#D0D7DE"
    border.width: 1
    clip: true

    // ==========================================
    // 统一的数据行模板 (Delegate)
    // ==========================================
    Component {
        id: uasbDelegate
        Rectangle {
            width: ListView.view ? ListView.view.width : 100
            // 🌟 优化1：压缩行高，表头28，数据行46（之前是30和55）
            height: modelData.type === "header" ? 28 : 46
            color: modelData.type === "header" ? "#ECEFF1" : ((index % 2 === 0) ? "#FFFFFF" : "#F9FAFB")

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#EEEEEE" }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0 // 压缩间距
                    Text {
                        text: modelData.n ? modelData.n : ""
                        font.pixelSize: modelData.type === "header" ? 11 : 12
                        font.bold: true
                        color: modelData.type === "header" ? "#455A64" : "#333333"
                        font.family: "Microsoft YaHei"
                    }
                    Text {
                        visible: modelData.type !== "header"
                        text: modelData.s ? modelData.s : ""
                        font.pixelSize: 9; color: "#888888"; font.family: "Microsoft YaHei"
                    }
                }

                ColumnLayout {
                    visible: modelData.type !== "header"
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: 2

                    Row {
                        Layout.alignment: Qt.AlignRight
                        Text {
                            text: (modelData.v !== undefined) ? modelData.v.toFixed(modelData.p ? modelData.p : 1) : "0.0"
                            color: modelData.a ? "#FF0000" : "#263238"
                            font.pixelSize: 14; font.bold: true; font.family: "Arial"
                        }
                        Text {
                            text: modelData.u ? modelData.u : ""
                            color: "#666666"; font.pixelSize: 9; font.family: "Arial"
                            Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 2
                        }
                    }

                    Rectangle {
                        width: 40; height: 3; radius: 1.5; color: "#E0E0E0"
                        Layout.alignment: Qt.AlignRight
                        Rectangle {
                            width: parent.width * 0.7
                            height: parent.height; radius: 1.5
                            color: modelData.a ? "#FF0000" : "#FF7043"
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent; spacing: 0

        // 🌟 优化2：压缩标题栏高度从 40 降到 34
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 34; color: "#37474F"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 10
                Text { text: "🔥 区二：加热与 UASB 厌氧"; color: "white"; font.pixelSize: 13; font.bold: true; font.family: "Microsoft YaHei" }
                Item { Layout.fillWidth: true }

                Rectangle {
                    width: 75; height: 20; radius: 4
                    color: root.isTempStable ? "#2E7D32" : "#D84315"
                    Text {
                        anchors.centerIn: parent
                        text: root.isTempStable ? "温度恒定" : "温度波动!"
                        color: "white"; font.pixelSize: 10; font.bold: true; font.family: "Microsoft YaHei"
                    }
                }
            }
        }

        // 🌟 优化3：启用滚动条和交互
        ListView {
            id: uasbListView
            Layout.fillWidth: true; Layout.fillHeight: true
            interactive: true   // 允许滑动
            clip: true          // 裁剪超出
            delegate: uasbDelegate

            // 滚动条支持
            ScrollBar.vertical: ScrollBar {
                width: 6
                policy: ScrollBar.AsNeeded
            }

            model: [
                { n: "--- 进水加热系统 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "出口水温", v: root.heaterOutletTemp, u: "℃", type: "temp", s: "目标: 35.0 ± 2.0", a: Math.abs(root.heaterOutletTemp - 35) > 2, p: 1 },

                { n: "--- UASB 厌氧塔监测 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "塔内平均温度", v: root.uasbInternalTemp, u: "℃", type: "temp", s: "厌氧菌活性关键", a: !root.isTempStable, p: 1 },
                { n: "塔内 pH 值", v: root.uasbPH, u: "pH", type: "ph", s: "产甲烷平衡监测", a: root.uasbPH < 6.7 || root.uasbPH > 7.4, p: 2 },

                { n: "--- 沼气产出监测 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "沼气瞬时流量", v: root.biogasFlow, u: "m³/h", type: "flow", s: "系统健康指标", a: false, p: 1 },
                { n: "集气管压力", v: root.biogasPressure, u: "kPa", type: "press", s: "防回火安全监测", a: root.biogasPressure > 5.0, p: 2 }
            ]
        }
    }
}
