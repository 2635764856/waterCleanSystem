import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】 - C++ 推送属性
    // ==========================================
    // MBR 池
    property real mbrLevel: 85.0           // MBR池液位 (%)
    property real mlssValue: 12000         // 污泥浓度 (mg/L, 范围: 8000-15000)

    // 气擦洗系统
    property real scourAirFlow: 150.5      // 擦洗空气流量 (m³/h)
    property real scourAirPress: 45.2       // 擦洗空气压力 (kPa)

    // 自吸泵与产水 (核心中的核心)
    property real permeateFlow: 35.2       // 产水流量 (m³/h)
    property real suctionPressure: -0.025  // 抽吸负压 (MPa, 警戒线: -0.04)

    // 清水槽
    property real clearWaterLevel: 40.0    // 清水槽液位 (%)

    // 逻辑：TMP 是否危急 (负压绝对值超过 0.04 即为危急)
    readonly property bool isTmpCritical: suctionPressure <= -0.04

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
        id: mbrDelegate
        Rectangle {
            width: ListView.view ? ListView.view.width : 100
            height: modelData.type === "header" ? 28 : 46
            color: modelData.type === "header" ? "#ECEFF1" : ((index % 2 === 0) ? "#FFFFFF" : "#F9FAFB")

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#EEEEEE" }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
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
                            color: modelData.a ? "#D32F2F" : "#263238"
                            font.pixelSize: 14; font.bold: true; font.family: "Arial"
                        }
                        Text {
                            text: modelData.u ? modelData.u : ""
                            color: "#666666"; font.pixelSize: 9; font.family: "Arial"
                            Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 2
                        }
                    }

                    // 状态指示条
                    Rectangle {
                        width: 45; height: 3; radius: 1.5; color: "#E0E0E0"
                        Layout.alignment: Qt.AlignRight
                        Rectangle {
                            width: parent.width * 0.8
                            height: parent.height; radius: 1.5
                            color: modelData.a ? "#D32F2F" : "#546E7A"
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent; spacing: 0

        // 标题栏 - 科技蓝灰 (代表膜过滤与精密)
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 34; color: "#455A64"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 10
                Text { text: "🛡️ 区四：MBR 膜分离监控"; color: "white"; font.pixelSize: 13; font.bold: true; font.family: "Microsoft YaHei" }
                Item { Layout.fillWidth: true }

                // TMP 膜状态实时指示
                Rectangle {
                    width: 85; height: 20; radius: 4
                    color: root.isTmpCritical ? "#D32F2F" : "#E8F5E9"
                    Text {
                        anchors.centerIn: parent
                        text: root.isTmpCritical ? "⚠️ 膜堵塞报警" : "✅ 膜通透正常"
                        color: root.isTmpCritical ? "#FFFFFF" : "#2E7D32"
                        font.pixelSize: 9; font.bold: true; font.family: "Microsoft YaHei"
                    }
                }
            }
        }

        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; interactive: true; clip: true
            delegate: mbrDelegate
            ScrollBar.vertical: ScrollBar { width: 6; policy: ScrollBar.AsNeeded }

            model: [
                { n: "--- MBR 膜池状态 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "膜池液位", v: root.mbrLevel, u: "%", type: "level", s: "须完全淹没膜组件", a: root.mbrLevel < 50, p: 1 },
                { n: "污泥浓度 MLSS", v: root.mlssValue, u: "mg/L", type: "data", s: "超15000须加大排泥", a: root.mlssValue > 15000, p: 0 },

                { n: "--- 气擦洗系统 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "擦洗空气流量", v: root.scourAirFlow, u: "m³/h", type: "flow", s: "物理冲刷防止粘附", a: root.scourAirFlow < 50, p: 1 },

                { n: "--- 产水与抽吸 (关键) ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "自吸泵产水流量", v: root.permeateFlow, u: "m³/h", type: "flow", s: "系统实际出水量", a: false, p: 1 },
                { n: "抽吸负压 (TMP)", v: root.suctionPressure, u: "MPa", type: "press", s: "警戒值: -0.04 MPa", a: root.isTmpCritical, p: 3 },

                { n: "--- 清水端状态 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "清水槽液位", v: root.clearWaterLevel, u: "%", type: "level", s: "高液位联锁停泵", a: root.clearWaterLevel > 95, p: 1 }
            ]
        }
    }
}
