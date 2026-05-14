import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】 - C++ 推送属性
    // ==========================================
    // 一级 A/O
    property real anoxic1_DO: 0.35        // 一级缺氧 DO (目标 < 0.5)
    property real aerobic1_DO: 2.5        // 一级好氧 DO (目标 2.0-3.0)

    // 二级 A/O
    property real anoxic2_DO: 0.42        // 二级缺氧 DO
    property real aerobic2_DO: 2.1        // 二级好氧 DO

    // 回流与加药
    property real returnFlow: 120.5       // 硝化液回流流量 (m³/h)
    property real carbonLevel: 65.0       // 碳源加料罐液位 (%)

    // 逻辑：DO 联动状态 (模拟风机自动控制)
    readonly property bool isBlowerLinked: true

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
        id: aoDelegate
        Rectangle {
            width: ListView.view ? ListView.view.width : 100
            height: modelData.type === "header" ? 28 : 46 // 压缩行高
            color: modelData.type === "header" ? "#E0F2F1" : ((index % 2 === 0) ? "#FFFFFF" : "#F8FBFA")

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
                        color: modelData.type === "header" ? "#00796B" : "#333333"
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
                            color: modelData.a ? "#D32F2F" : "#006064"
                            font.pixelSize: 14; font.bold: true; font.family: "Arial"
                        }
                        Text {
                            text: modelData.u ? modelData.u : ""
                            color: "#666666"; font.pixelSize: 9; font.family: "Arial"
                            Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 2
                        }
                    }

                    // 目标区间指示器 (DO 专用)
                    Rectangle {
                        width: 45; height: 3; radius: 1.5; color: "#E0E0E0"
                        Layout.alignment: Qt.AlignRight
                        Rectangle {
                            width: parent.width * 0.8
                            height: parent.height; radius: 1.5
                            color: modelData.a ? "#D32F2F" : "#4DB6AC"
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent; spacing: 0

        // 标题栏 - 青蓝色 (代表氧气与流动)
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 34; color: "#00897B"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 10
                Text { text: "🍃 区三：多级 A/O 脱氮"; color: "white"; font.pixelSize: 13; font.bold: true; font.family: "Microsoft YaHei" }
                Item { Layout.fillWidth: true }

                // 风机联动状态指示
                Rectangle {
                    width: 75; height: 20; radius: 4
                    color: root.isBlowerLinked ? "#E8F5E9" : "#FFEBEE"
                    Text {
                        anchors.centerIn: parent
                        text: root.isBlowerLinked ? "风机联动中" : "手动控制"
                        color: root.isBlowerLinked ? "#2E7D32" : "#D32F2F"
                        font.pixelSize: 9; font.bold: true; font.family: "Microsoft YaHei"
                    }
                }
            }
        }

        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; interactive: true; clip: true
            delegate: aoDelegate
            ScrollBar.vertical: ScrollBar { width: 6; policy: ScrollBar.AsNeeded }

            model: [
                { n: "--- 一级 A/O 生化段 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "一级缺氧池 DO", v: root.anoxic1_DO, u: "mg/L", type: "do", s: "反硝化区 | 目标<0.5", a: root.anoxic1_DO > 0.5, p: 2 },
                { n: "一级好氧池 DO", v: root.aerobic1_DO, u: "mg/L", type: "do", s: "硝化区 | 目标2.0-3.0", a: root.aerobic1_DO < 2.0 || root.aerobic1_DO > 3.5, p: 1 },

                { n: "--- 二级 A/O 生化段 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "二级缺氧池 DO", v: root.anoxic2_DO, u: "mg/L", type: "do", s: "深度脱氮区", a: root.anoxic2_DO > 0.5, p: 2 },
                { n: "二级好氧池 DO", v: root.aerobic2_DO, u: "mg/L", type: "do", s: "残余氨氮去除", a: root.aerobic2_DO < 1.8, p: 1 },

                { n: "--- 回流与碳源监控 ---", type: "header", v: 0, u: "", s: "", a: false, p: 1 },
                { n: "硝化液回流量", v: root.returnFlow, u: "m³/h", type: "flow", s: "建议值: 2-4倍进水", a: false, p: 1 },
                { n: "碳源罐液位", v: root.carbonLevel, u: "%", type: "level", s: "二级缺氧池补充食物", a: root.carbonLevel < 20, p: 1 }
            ]
        }
    }
}
