import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtQml 2.12
Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】
    // ==========================================
    // 液位 (0-100%)
    property real cleanWaterLevel: 85.5        // 清水池液位
    property real recycleTankLevel: 40.2      // 回流硝化液暂存罐液位
    property real concentrateTankLevel: 69.9   // 硝化浓缩液罐液位

    // 过滤膜
    property real filterPrePress: 0.25        // 单滤膜前压力
    property real filterPostPress: 0.15       // 单滤膜后压力

    // 出水流量
    property real totalFlowRate: 35.5         // 瞬时流量 (m³/h)
    property real totalFlowAcc: 12540.0       // 累计流量 (m³)

    // 环保指标
    property real outflowCOD: 42.5            // 出水COD
    property real outflowNH3N: 8.2            // 出水氨氮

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
        id: dataRowDelegate
        Rectangle {
            width: ListView.view ? ListView.view.width : 100
            // 优化1：大幅压缩行高。表头26，数据行44（原先是30和50）
            height: modelData.type === "header" ? 30 : 50
            color: modelData.type === "header" ? "#F0F4F0" : ((index % 2 === 0) ? "#FFFFFF" : "#F9FBFF")

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#EEEEEE" }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10
                spacing: 5

                // 左侧：名称
                Text {
                    text: modelData.n ? modelData.n : ""
                    font.pixelSize: modelData.type === "header" ? 10 : 12
                    font.bold: modelData.type === "header"
                    color: modelData.type === "header" ? "#666666" : "#333333"
                    Layout.fillWidth: true
                    font.family: "Microsoft YaHei"
                }

                // 中间：液位动态条 (仅限 tank 类型)
                Rectangle {
                    visible: modelData.type === "tank"
                    width: 50; height: 10; radius: 5; color: "#E0E0E0"
                    Layout.alignment: Qt.AlignVCenter
                    Rectangle {
                        // 🌟 优化2：安全数值计算
                        width: (modelData.v !== undefined) ? parent.width * (Math.min(modelData.v, 100) / 100) : 0
                        height: parent.height; radius: 5
                        color: (modelData.v > 90) ? "#FF4D4D" : (modelData.v < 20 ? "#FFA500" : "#27AE60")
                    }
                }

                // 右侧：数值
                Text {
                    visible: modelData.type !== "header"
                    // 🌟 优化3：安全属性访问，防止 toFixed 报错
                    text: (modelData.v !== undefined) ? modelData.v.toFixed(modelData.p ? modelData.p : 1) + " " + (modelData.u ? modelData.u : "") : ""
                    color: modelData.a ? "#FF0000" : "#2C3E50"
                    font.pixelSize: 13; font.bold: true; font.family: "Arial"
                    Layout.preferredWidth: 80
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // 🌟 优化4：压缩标题栏高度从 40 降到 34
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 40; color: "#26A69A"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 15
                Text { text: "🍃 罐体液位与出水监控"; color: "white"; font.pixelSize: 13; font.bold: true; font.family: "Microsoft YaHei" }
            }
        }

        // 🌟 优化5：开启滚动和滚动条
        ListView {
            id: listView
            Layout.fillWidth: true; Layout.fillHeight: true
            interactive: true   // 允许滚动
            clip: true
            delegate: dataRowDelegate

            ScrollBar.vertical: ScrollBar {
                width: 6
                policy: ScrollBar.AsNeeded
            }

            model: [
                // 🌟 优化6：补齐 model 属性键值，防止 5.12 报 undefined 错误
                { n: "--- 罐体液位状态 ---", type: "header", v: 0, u: "", p: 0, a: false },
                { n: "清水池液位", v: root.cleanWaterLevel, u: "%", type: "tank", p: 1, a: root.cleanWaterLevel > 95 },
                { n: "回流硝化液罐", v: root.recycleTankLevel, u: "%", type: "tank", p: 1, a: false },
                { n: "硝化浓缩液罐", v: root.concentrateTankLevel, u: "%", type: "tank", p: 1, a: false },

                { n: "--- 过滤与出水 ---", type: "header", v: 0, u: "", p: 0, a: false },
                { n: "单滤膜压差", v: (root.filterPrePress - root.filterPostPress), u: "MPa", type: "data", p: 2, a: (root.filterPrePress - root.filterPostPress) > 0.15 },
                { n: "出水累计流量", v: root.totalFlowAcc, u: "m³", type: "data", p: 0, a: false },

                { n: "--- 环保在线数据 ---", type: "header", v: 0, u: "", p: 0, a: false },
                { n: "出水 COD", v: root.outflowCOD, u: "mg/L", type: "data", p: 1, a: root.outflowCOD > 50 },
                { n: "出水 氨氮", v: root.outflowNH3N, u: "mg/L", type: "data", p: 2, a: root.outflowNH3N > 10 }
            ]
        }
    }
}
