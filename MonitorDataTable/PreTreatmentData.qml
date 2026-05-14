import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
// import QtQml 2.12 // 5.12中通常不需要额外import这个

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】
    // ==========================================
    property real pacLevel: 15.5
    property real pamLevel: 65.0
    property real adjustTankLevel: 45.2
    property real coagTankLevel: 50.5
    property real inletPH: 8.2

    readonly property bool isPHDanger: inletPH < 6.5 || inletPH > 7.5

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
            // 🌟 优化1：压缩高度。表头28，数据行46（原先是30和55）
            height: modelData.type === "header" ? 28 : 46
            color: modelData.type === "header" ? "#FFF8E1" : ((index % 2 === 0) ? "#FFFFFF" : "#FDFDFD")

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#EEEEEE" }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0 // 🌟 优化2：压缩内部间距
                    Text {
                        text: modelData.n ? modelData.n : ""
                        font.pixelSize: modelData.type === "header" ? 11 : 12
                        font.bold: true
                        color: modelData.type === "header" ? "#F57F17" : "#333333"
                        font.family: "Microsoft YaHei"
                    }
                    Text {
                        visible: modelData.type !== "header"
                        text: modelData.s ? modelData.s : ""
                        font.pixelSize: 9 // 🌟 稍微缩小字体
                        color: "#888888"
                        font.family: "Microsoft YaHei"
                    }
                }

                ColumnLayout {
                    visible: modelData.type !== "header"
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: 2

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        Text {
                            text: (modelData.v !== undefined) ? modelData.v.toFixed(1) : "0.0"
                            color: modelData.a ? "#D32F2F" : "#2C3E50"
                            font.pixelSize: 15; font.bold: true; font.family: "Arial"
                        }
                        Text {
                            text: modelData.u ? modelData.u : ""
                            color: "#666666"; font.pixelSize: 9; font.family: "Arial"
                            Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 2
                        }
                    }

                    Rectangle {
                        width: 40; height: 3; radius: 1.5; color: "#E0E0E0" // 🌟 缩小进度条
                        Layout.alignment: Qt.AlignRight
                        Rectangle {
                            width: (modelData.type === "ph") ? parent.width : (modelData.v !== undefined ? parent.width * (Math.min(modelData.v, 100) / 100) : 0)
                            height: parent.height; radius: 1.5
                            color: modelData.a ? "#D32F2F" : "#FBC02D"

                            SequentialAnimation on opacity {
                                running: modelData.a ? modelData.a : false
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.3; duration: 600 }
                                NumberAnimation { to: 1.0; duration: 600 }
                            }
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // 🌟 优化3：压缩标题栏高度从 40 降到 34
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 34; color: "#F57C00"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 10
                Text { text: "🧪 区一：预处理与加药"; color: "white"; font.pixelSize: 13; font.bold: true; font.family: "Microsoft YaHei" }
                Item { Layout.fillWidth: true }

                Rectangle {
                    width: 80; height: 20; radius: 4
                    color: root.isPHDanger ? "#D32F2F" : "#388E3C"
                    Text {
                        anchors.centerIn: parent
                        text: root.isPHDanger ? "⚠️ UASB 危险" : "✅ 菌种安全"
                        color: "white"; font.pixelSize: 9; font.bold: true; font.family: "Microsoft YaHei"
                    }
                }
            }
        }

        // 🌟 优化4：开启滚动支持
        ListView {
            id: preTreatmentListView
            Layout.fillWidth: true; Layout.fillHeight: true
            interactive: true   // 允许手动滚动
            clip: true          // 必须裁剪，防止内容溢出到标题栏外
            delegate: dataRowDelegate

            // 🌟 增加滚动条指示
            ScrollBar.vertical: ScrollBar {
                width: 6
                policy: ScrollBar.AsNeeded
            }

            model: [
                { n: "--- PAC/PAM 加药系统 ---", type: "header", v: 0, u: "", s: "", a: false },
                { n: "PAC 加药罐", v: root.pacLevel, u: "%", type: "level", s: "防止混凝失效", a: root.pacLevel < 20 },
                { n: "PAM 加药罐", v: root.pamLevel, u: "%", type: "level", s: "低液位补药提醒", a: root.pamLevel < 20 },

                { n: "--- 调节与沉淀 ---", type: "header", v: 0, u: "", s: "", a: false },
                { n: "调节池液位", v: root.adjustTankLevel, u: "%", type: "level", s: "联锁进水泵", a: root.adjustTankLevel > 90 || root.adjustTankLevel < 10 },
                { n: "沉淀池液位", v: root.coagTankLevel, u: "%", type: "level", s: "泥水分离缓冲", a: root.coagTankLevel > 90 },
                { n: "调节池进水 pH", v: root.inletPH, u: "pH", type: "ph", s: "中性范围: 6.5~7.5", a: root.isPHDanger }
            ]
        }
    }
}
