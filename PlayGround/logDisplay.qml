import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

Rectangle {
    id: root
    color: "#F5F6F8"

    readonly property bool hasLogService: typeof operationLogService !== "undefined" && operationLogService !== null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 12

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 72
            color: "#FFFFFF"
            radius: 6

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 20
                spacing: 6

                Text {
                    text: "系统操作日志"
                    font.pixelSize: 20
                    font.bold: true
                    color: "#2C3E50"
                    font.family: "Microsoft YaHei"
                }

                Text {
                    text: root.hasLogService ? ("保存路径: " + operationLogService.savePath) : "保存路径: 未连接"
                    font.pixelSize: 13
                    color: "#607D8B"
                    font.family: "Microsoft YaHei"
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            color: "#E8ECEF"
            border.color: "#D0D7DE"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                spacing: 15

                Text { text: "ID"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 1; Layout.fillWidth: true }
                Text { text: "操作内容"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 6; Layout.fillWidth: true }
                Text { text: "操作用户ID"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 2; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter }
                Text { text: "操作时间"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 3; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter }
            }
        }

        ListView {
            id: listView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.hasLogService ? operationLogService : null

            ScrollBar.vertical: ScrollBar {
                width: 8
                active: true
            }

            delegate: Rectangle {
                width: listView.width
                height: 60
                color: index % 2 === 0 ? "#FFFFFF" : "#F7F9FB"

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: "#EBEBEB"
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 15

                    Text {
                        text: logId
                        color: "#999999"
                        font.pixelSize: 16
                        font.family: "Arial"
                        Layout.preferredWidth: 1
                        Layout.fillWidth: true
                    }

                    Text {
                        text: content
                        color: "#34495E"
                        font.pixelSize: 17
                        font.bold: true
                        font.family: "Microsoft YaHei"
                        elide: Text.ElideRight
                        Layout.preferredWidth: 6
                        Layout.fillWidth: true
                    }

                    Text {
                        text: operatorUserId
                        color: "#16A085"
                        font.pixelSize: 16
                        font.bold: true
                        font.family: "Microsoft YaHei"
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 2
                        Layout.fillWidth: true
                    }

                    Text {
                        text: time
                        color: "#666666"
                        font.pixelSize: 16
                        font.family: "Arial"
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 3
                        Layout.fillWidth: true
                    }
                }
            }

            footer: Item {
                width: listView.width
                height: root.hasLogService && operationLogService.count === 0 ? 120 : 0

                Text {
                    anchors.centerIn: parent
                    visible: parent.height > 0
                    text: "暂无日志记录"
                    font.pixelSize: 16
                    color: "#90A4AE"
                    font.family: "Microsoft YaHei"
                }
            }
        }
    }
}
