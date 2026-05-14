import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

Rectangle {
    id: root
    width: parent ? parent.width : 1600
    height: parent ? parent.height : 1000
    color: "#F5F6F8"

    readonly property bool hasAlarmHistoryService: typeof alarmHistoryService !== "undefined" && alarmHistoryService !== null
    readonly property bool hasTrashProcessBackend: typeof trashProcessBackend !== "undefined" && trashProcessBackend !== null
    readonly property var processSnapshot: hasTrashProcessBackend ? trashProcessBackend.snapshot : ({})
    readonly property var previewAlarmRecords: [
        {
            alarmId: "101",
            area: "生化处理段",
            content: "DO 超出安全范围：0.50 mg/L",
            time: "2026-04-30 10:05:12",
            isProcessed: false,
            handlerName: "-"
        },
        {
            alarmId: "102",
            area: "MBR 膜池",
            content: "跨膜压差 TMP 过高：0.052 MPa",
            time: "2026-04-30 10:12:45",
            isProcessed: false,
            handlerName: "-"
        },
        {
            alarmId: "103",
            area: "UASB 厌氧段",
            content: "内部温度超出安全范围：38.2 ℃",
            time: "2026-04-30 10:15:30",
            isProcessed: false,
            handlerName: "-"
        },
        {
            alarmId: "099",
            area: "药剂系统",
            content: "PAC 储量偏低：18.5 %",
            time: "2026-04-30 09:30:15",
            isProcessed: true,
            handlerName: "系统管理员"
        }
    ]
    readonly property var alarmRecords: hasAlarmHistoryService
                                        ? alarmHistoryService.records
                                        : (hasTrashProcessBackend
                                           ? snapshotList("alarmHistoryRecords", [])
                                           : previewAlarmRecords)

    // 从后台快照中读取告警记录列表，供无数据库服务时回退显示。
    function snapshotList(key, fallbackValue) {
        var value = processSnapshot[key]
        return value === undefined || value === null ? fallbackValue : value
    }

    // 统一把空值替换为占位文本，避免列表里出现空白单元格。
    function displayText(value, fallbackValue) {
        return value === undefined || value === null || value === "" ? fallbackValue : String(value)
    }

    // 优先调用数据库服务处理告警；没有服务时退回后台快照处理逻辑。
    function processRecord(alarmId) {
        if (hasAlarmHistoryService) {
            alarmHistoryService.processAlarm(String(alarmId), "系统管理员")
            return
        }
        if (!hasTrashProcessBackend) {
            return
        }
        trashProcessBackend.processAlarm(String(alarmId), "系统管理员")
    }

    // 页面首次加载时主动刷新一遍告警历史。
    Component.onCompleted: {
        if (hasAlarmHistoryService) {
            alarmHistoryService.refresh()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 55
            color: "#FFFFFF"
            radius: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 20
                text: "报警历史记录与处理中枢"
                font.pixelSize: 20
                font.bold: true
                color: "#333333"
                font.family: "Microsoft YaHei"
            }
        }

        Item {
            Layout.preferredHeight: 15
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            color: "#E3E8EE"
            border.color: "#D0D7DE"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                spacing: 15

                Text { text: "ID"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 70 }
                Text { text: "所属区域"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 200 }
                Text { text: "报警内容描述"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.fillWidth: true }
                Text { text: "触发时间"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 180 }
                Text { text: "操作状态"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 100; horizontalAlignment: Text.AlignHCenter }
                Text { text: "处理人"; font.bold: true; font.pixelSize: 16; color: "#444"; Layout.preferredWidth: 100; horizontalAlignment: Text.AlignHCenter }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: listView
                anchors.fill: parent
                clip: true
                model: root.alarmRecords

                ScrollBar.vertical: ScrollBar {
                    width: 8
                    active: true
                }

                delegate: Rectangle {
                    width: listView.width
                    height: 65
                    readonly property var rowData: modelData || ({})
                    readonly property bool processed: Boolean(rowData.isProcessed)

                    color: processed ? (index % 2 === 0 ? "#FFFFFF" : "#F4F6F9")
                                     : (index % 2 === 0 ? "#FFF0F0" : "#FFEBEB")

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: "#E0E0E0"
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.rightMargin: 20
                        spacing: 15

                        Text {
                            text: root.displayText(rowData.alarmId, "-")
                            color: "#777777"
                            font.pixelSize: 15
                            font.family: "Arial"
                            Layout.preferredWidth: 70
                        }

                        Text {
                            text: root.displayText(rowData.area, "-")
                            color: "#333333"
                            font.pixelSize: 16
                            font.bold: true
                            font.family: "Microsoft YaHei"
                            Layout.preferredWidth: 200
                            elide: Text.ElideRight
                        }

                        Text {
                            text: root.displayText(rowData.content, "-")
                            color: processed ? "#666666" : "#D32F2F"
                            font.pixelSize: 16
                            font.bold: !processed
                            font.family: "Microsoft YaHei"
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Text {
                            text: root.displayText(rowData.time, "-")
                            color: "#666666"
                            font.pixelSize: 15
                            font.family: "Arial"
                            Layout.preferredWidth: 180
                        }

                        Button {
                            Layout.preferredWidth: 100
                            Layout.preferredHeight: 38
                            text: processed ? "已处理" : "未处理"
                            enabled: !processed && (root.hasAlarmHistoryService || root.hasTrashProcessBackend)

                            background: Rectangle {
                                radius: 4
                                color: parent.enabled ? (parent.pressed ? "#C62828" : "#E53935") : "#E0E0E0"
                            }

                            contentItem: Text {
                                text: parent.text
                                color: parent.enabled ? "#FFFFFF" : "#999999"
                                font.pixelSize: 15
                                font.bold: true
                                font.family: "Microsoft YaHei"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            onClicked: root.processRecord(root.displayText(rowData.alarmId, ""))
                        }

                        Text {
                            text: root.displayText(rowData.handlerName, "-")
                            color: processed ? "#2E7D32" : "#BBBBBB"
                            font.pixelSize: 15
                            font.bold: true
                            font.family: "Microsoft YaHei"
                            Layout.preferredWidth: 100
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: listView.count === 0
                text: "当前暂无报警记录"
                color: "#94A3B8"
                font.pixelSize: 18
                font.family: "Microsoft YaHei"
            }
        }
    }
}
