import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtQml 2.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】 - C++ 推送属性
    // ==========================================
    property real hpPumpPrePressure: 0.15     // 高压泵前压力
    property real hpPumpPostPressure: 2.85    // 高压泵后压力
    property real towerInletPH: 3.5           // 铁碳塔进水 pH
    property real towerOutletORP: 280         // 铁碳塔出水 ORP (mV)

    Layout.fillWidth: true
    Layout.fillHeight: true
    color: "#FFFFFF"
    radius: 8
    border.color: "#D0D7DE"
    border.width: 1
    clip: true

    // ==========================================
    // 数据行模板 (Delegate)
    // ==========================================
    Component {
        id: dataRowDelegate
        Rectangle {
            width: ListView.view ? ListView.view.width : 100
            height: 55 // 稍微加高一点，方便阅读
            color: (index % 2 === 0) ? "#FFFFFF" : "#F9FBFF"
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#EEEEEE" }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Text { text: modelData.n; font.pixelSize: 12; font.bold: true; color: "#333333"; font.family: "Microsoft YaHei" }
                    Text { text: modelData.s; font.pixelSize: 10; color: "#777777"; font.family: "Microsoft YaHei"; wrapMode: Text.WordWrap; Layout.maximumWidth: 120 }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignRight
                    Text {
                        text: modelData.v.toFixed(modelData.p) + " " + modelData.u
                        color: modelData.a ? "#FF4D4D" : "#2C3E50"
                        font.pixelSize: 15; font.bold: true; font.family: "Arial"
                    }
                    Rectangle {
                        width: 35; height: 3; radius: 1.5; anchors.right: parent.right
                        color: modelData.a ? "#FF4D4D" : "#455A64"
                        SequentialAnimation on opacity {
                            running: modelData.a; loops: Animation.Infinite
                            NumberAnimation { to: 0.3; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // 标题栏 - 采用工业灰/碳色
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 40; color: "#455A64"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 15
                Text { text: "⚙️ 反应与泵送监控 (Reaction & Pump)"; color: "white"; font.pixelSize: 14; font.bold: true; font.family: "Microsoft YaHei" }
            }
        }

        // 列表区
        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; interactive: false; clip: true
            delegate: dataRowDelegate
            model: [
                { n: "高压泵前压力", v: root.hpPumpPrePressure, u: "MPa", s: "入口真空度监测", a: root.hpPumpPrePressure < 0.05, p: 2 },
                { n: "高压泵后压力", v: root.hpPumpPostPressure, u: "MPa", s: "出口高压监测", a: root.hpPumpPostPressure > 4.0, p: 2 },
                { n: "铁碳塔进水 pH", v: root.towerInletPH, u: "pH", s: "目标范围: 3.0-4.0", a: (root.towerInletPH > 4.5 || root.towerInletPH < 2.5), p: 1 },
                { n: "铁碳塔出水 ORP", v: root.towerOutletORP, u: "mV", s: "微电解反应效能", a: false, p: 0 }
            ]
        }
    }
}
