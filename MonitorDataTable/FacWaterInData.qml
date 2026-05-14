import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】
    // ==========================================
    property real feedPrePressure: 0.12
    property real feedPostPressure: 1.85
    property real feedFlow: 45.0
    property real feedConductivity: 1250.0

    property real permeateFlow: 33.5
    property real permeateConductivity: 45.0

    property real concentrateFlow: 11.5
    property real concentratePressure: 1.65

    // 【计算属性】
    readonly property real tmpValue: ((feedPostPressure + concentratePressure) / 2).toFixed(2)
    readonly property real recoveryRate: feedFlow > 0 ? ((permeateFlow / feedFlow) * 100).toFixed(1) : 0

    // 样式颜色
    readonly property color colorFeed: "#0055FF"
    readonly property color colorPermeate: "#00BFFF"
    readonly property color colorConcentrate: "#800080"

    Layout.fillWidth: true
    Layout.fillHeight: true
    color: "#FFFFFF"
    radius: 8
    border.color: "#D0D7DE"
    border.width: 1
    clip: true

    // ==========================================
    // 1. 定义行模板 (5.12 兼容写法)
    // ==========================================
    Component {
        id: dataRowDelegate
        Rectangle {
            width: ListView.view ? ListView.view.width : 100
            height: 50
            // 根据 index 设置交替背景色
            color: (index % 2 === 0) ? "#FFFFFF" : "#F9FBFF"

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#EEEEEE" }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Text { text: modelData.n; font.pixelSize: 12; font.bold: true; color: "#333333"; font.family: "Microsoft YaHei" }
                    Text { text: modelData.s; font.pixelSize: 10; color: "#999999"; font.family: "Microsoft YaHei" }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignRight
                    Text {
                        text: modelData.v.toFixed(2) + " " + modelData.u
                        color: modelData.a ? "#FF0000" : "#2C3E50"
                        font.pixelSize: 14; font.bold: true; font.family: "Arial"
                    }
                    Rectangle {
                        width: 30; height: 3; radius: 1.5; anchors.right: parent.right
                        color: modelData.a ? "#FF0000" : "#27AE60"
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

    // ==========================================
    // 2. 主布局内容
    // ==========================================
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // 顶部标题
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 40; color: "#34495E"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 15
                Text { text: "🛡️ 核心膜组件监控 (NF/RO Unit)"; color: "white"; font.pixelSize: 15; font.bold: true; font.family: "Microsoft YaHei" }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 110; height: 24; radius: 12; color: "#27AE60"
                    Text { anchors.centerIn: parent; text: "回收率: " + root.recoveryRate + "%"; color: "white"; font.bold: true; font.pixelSize: 12 }
                }
            }
        }

        // 下方三列布局
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            anchors.margins: 10
            spacing: 12

            // 左：进水监控
            Rectangle {
                Layout.fillHeight: true; Layout.fillWidth: true; Layout.preferredWidth: 1
                radius: 6; border.color: "#E0E0E0"; border.width: 1
                ColumnLayout {
                    anchors.fill: parent; spacing: 0
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 30; color: root.colorFeed; radius: 5
                        Text { anchors.centerIn: parent; text: "进水监控 (Feed)"; color: "white"; font.bold: true; font.pixelSize: 13 }
                    }
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; interactive: false; clip: true
                        delegate: dataRowDelegate
                        model: [
                            { n: "泵前压力", v: root.feedPrePressure, u: "MPa", s: "低压保护", a: root.feedPrePressure < 0.05 },
                            { n: "膜前压力", v: root.feedPostPressure, u: "MPa", s: "高压监测", a: root.feedPostPressure > 2.2 },
                            { n: "进水流量", v: root.feedFlow, u: "m³/h", s: "负荷流量", a: false },
                            { n: "进水电导率", v: root.feedConductivity, u: "μS/cm", s: "进水盐分", a: false }
                        ]
                    }
                }
            }

            // 中：TMP + 产水监控
            ColumnLayout {
                Layout.fillHeight: true; Layout.fillWidth: true; Layout.preferredWidth: 1
                spacing: 10
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 75; color: "#FDF2E9"; radius: 6; border.color: "#E67E22"
                    Column {
                        anchors.centerIn: parent; spacing: 2
                        Text { text: "TMP 跨膜压差"; color: "#D35400"; font.pixelSize: 12; anchors.horizontalCenter: parent.horizontalCenter }
                        Text { text: root.tmpValue + " MPa"; color: "#D35400"; font.pixelSize: 22; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 6; border.color: "#E0E0E0"; border.width: 1
                    ColumnLayout {
                        anchors.fill: parent; spacing: 0
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 30; color: root.colorPermeate; radius: 5
                            Text { anchors.centerIn: parent; text: "产水监控 (Permeate)"; color: "white"; font.bold: true; font.pixelSize: 13 }
                        }
                        ListView {
                            Layout.fillWidth: true; Layout.fillHeight: true; interactive: false; clip: true
                            delegate: dataRowDelegate
                            model: [
                                { n: "产水流量", v: root.permeateFlow, u: "m³/h", s: "实际产量", a: false },
                                { n: "产水电导率", v: root.permeateConductivity, u: "μS/cm", s: "破膜监测", a: root.permeateConductivity > 100 }
                            ]
                        }
                    }
                }
            }

            // 右：浓缩液
            Rectangle {
                Layout.fillHeight: true; Layout.fillWidth: true; Layout.preferredWidth: 1
                radius: 6; border.color: "#E0E0E0"; border.width: 1
                ColumnLayout {
                    anchors.fill: parent; spacing: 0
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 30; color: root.colorConcentrate; radius: 5
                        Text { anchors.centerIn: parent; text: "浓缩液监控 (Reject)"; color: "white"; font.bold: true; font.pixelSize: 13 }
                    }
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; interactive: false; clip: true
                        delegate: dataRowDelegate
                        model: [
                            { n: "浓水流量", v: root.concentrateFlow, u: "m³/h", s: "回收评估", a: false },
                            { n: "浓水压力", v: root.concentratePressure, u: "MPa", s: "出口压力", a: false }
                        ]
                    }
                }
            }
        }
    }
}
