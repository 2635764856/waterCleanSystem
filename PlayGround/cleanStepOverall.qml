import QtQuick 2.0
import QtQuick.Controls 2.12
import QtQuick.Shapes 1.12
import QtQuick.Layouts 1.12
import "../SelfDesignedParts"

Rectangle {
    id: overviewRoot

    readonly property bool hasTrashProcessBackend: typeof trashProcessBackend !== "undefined" && trashProcessBackend !== null
    readonly property var processSnapshot: hasTrashProcessBackend ? trashProcessBackend.snapshot : ({})

    // 从后台快照读取数值型工艺指标。
    function snapshotNumber(key, fallbackValue) {
        var value = processSnapshot[key]
        var parsedValue = Number(value)
        return value === undefined || isNaN(parsedValue) ? fallbackValue : parsedValue
    }

    // 从后台快照读取布尔型开关量，并兼容字符串形式。
    function snapshotBool(key, fallbackValue) {
        var value = processSnapshot[key]
        if (value === undefined) {
            return fallbackValue
        }
        if (typeof value === "string") {
            return value === "true" || value === "1"
        }
        return Boolean(value)
    }

    // 按液位阈值换算状态等级：0 正常、1 预警、2 报警。
    function levelStatus(value) {
        if (value < 15 || value > 92) {
            return 2
        }
        if (value < 25 || value > 85) {
            return 1
        }
        return 0
    }

    // 按过滤压差阈值换算状态等级。
    function filterStatus(value) {
        if (value > 60) {
            return 2
        }
        if (value > 48) {
            return 1
        }
        return 0
    }

    // 按 DO 安全区间换算状态等级。
    function doStatus(value) {
        if (value < 1.5 || value > 4.0) {
            return 2
        }
        if (value < 1.8 || value > 3.5) {
            return 1
        }
        return 0
    }

    // 按 MLSS 安全区间换算状态等级。
    function mlssStatus(value) {
        if (value < 2600 || value > 4400) {
            return 2
        }
        if (value < 3000 || value > 4100) {
            return 1
        }
        return 0
    }

    // 按高级处理进水压力情况换算状态等级。
    function pressureStatus(value) {
        if (value > 2.3 || (transferToFacOpen && value < 0.4)) {
            return 2
        }
        if (value > 2.0 || (transferToFacOpen && value < 0.8)) {
            return 1
        }
        return 0
    }

    // 按出水电导率阈值换算状态等级。
    function conductivityStatus(value) {
        if (value > 520) {
            return 2
        }
        if (value > 450) {
            return 1
        }
        return 0
    }

    readonly property bool overallInletOpen: snapshotBool("valve15Open", true)
    readonly property bool transferToFacOpen: snapshotBool("valve10Open", true)
    readonly property bool facOutletOpen: snapshotBool("valve14Open", true)
    readonly property real inletTankLevel: snapshotNumber("overallInletTankLevel", 40.4)
    readonly property bool pretreatmentFeedAvailable: overallInletOpen || inletTankLevel > 12.0
    readonly property color inletPipeColor: overallInletOpen ? "blue" : "#B0BEC5"
    readonly property color biochemPipeColor: pretreatmentFeedAvailable ? "blue" : "#B0BEC5"
    readonly property color advancedPipeColor: transferToFacOpen ? "lightblue" : "#B0BEC5"
    readonly property color outletPipeColor: facOutletOpen ? "lightblue" : "#B0BEC5"
    readonly property var overallTableData: [
        {
            area: "进水储罐",
            param: "液位",
            value: inletTankLevel,
            unit: "%",
            status: levelStatus(inletTankLevel)
        },
        {
            area: "进水储罐",
            param: "进水流量",
            value: snapshotNumber("overallInletFlow", 125.5),
            unit: "m3/h",
            status: overallInletOpen ? 0 : 1
        },
        {
            area: "大颗粒杂质过滤",
            param: "前后压差",
            value: snapshotNumber("overallFilterDiff", 45.2),
            unit: "kPa",
            status: filterStatus(snapshotNumber("overallFilterDiff", 45.2))
        },
        {
            area: "生物-化学处理系统",
            param: "DO",
            value: snapshotNumber("overallBiochemDO", 2.1),
            unit: "mg/L",
            status: doStatus(snapshotNumber("overallBiochemDO", 2.1))
        },
        {
            area: "生物-化学处理系统",
            param: "MLSS",
            value: snapshotNumber("overallBiochemMLSS", 3500.0),
            unit: "mg/L",
            status: mlssStatus(snapshotNumber("overallBiochemMLSS", 3500.0))
        },
        {
            area: "纳滤/反渗透系统",
            param: "进水压力",
            value: snapshotNumber("overallRoFeedPressure", 1.85),
            unit: "MPa",
            status: transferToFacOpen ? pressureStatus(snapshotNumber("overallRoFeedPressure", 1.85)) : 1
        },
        {
            area: "出水端",
            param: "电导率",
            value: snapshotNumber("overallOutletConductivity", 450.0),
            unit: "uS/cm",
            status: facOutletOpen ? conductivityStatus(snapshotNumber("overallOutletConductivity", 450.0)) : 1
        }
    ]

    Layout.fillHeight: true
    Layout.fillWidth: true
    color: "grey"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 20

        Rectangle {
            id: flowDiagramArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 5
            color: "#FFFFFF"
            radius: 8
            border.color: "#E0E4E8"

            WaterTank {
                id: inletTank
                tankName: "进水存储池"
                tankHatColor: "blue"
                maxLevel: 100
                currentLevel: overviewRoot.inletTankLevel
                x: 200
                y: 200
            }

            Shape {
                id: complexPipe1
                anchors.fill: parent
                ShapePath {
                    strokeWidth: 12
                    strokeColor: overviewRoot.inletPipeColor
                    startX: 35
                    startY: 50
                    fillColor: "transparent"
                    PathLine { x: 35; y: 200 }
                    PathLine { x: 165; y: 200 }
                }
                PipeValve {
                    id: overallValve1
                    isOpen: overviewRoot.overallInletOpen
                    width: 20
                    height: 30
                    x: 100
                    y: 185
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.overallInletOpen ? "关闭总览进水阀" : "开启总览进水阀")
                                        trashProcessBackend.toggleValve(15)
                                    }
                }
                Text {
                    x: 25
                    y: 25
                    text: qsTr("进水")
                    font.pixelSize: 18
                    color: "black"
                }
            }

            Shape {
                id: complexPipe2
                anchors.fill: parent
                ShapePath {
                    strokeWidth: 12
                    strokeColor: overviewRoot.biochemPipeColor
                    startX: 235
                    startY: 200
                    fillColor: "transparent"
                    PathLine { x: 300; y: 200 }
                }
                Rectangle { id: lv1; width: 5; height: 100; x: 310; y: 150; color: overviewRoot.pretreatmentFeedAvailable ? "green" : "#B0BEC5" }
                Rectangle { id: lv2; width: 5; height: 100; x: 320; y: 150; color: overviewRoot.pretreatmentFeedAvailable ? "green" : "#B0BEC5" }
                Rectangle { id: lv3; width: 5; height: 100; x: 330; y: 150; color: overviewRoot.pretreatmentFeedAvailable ? "green" : "#B0BEC5" }
                Rectangle { id: lv4; width: 5; height: 100; x: 340; y: 150; color: overviewRoot.pretreatmentFeedAvailable ? "green" : "#B0BEC5" }
                Rectangle { id: lv5; width: 5; height: 100; x: 350; y: 150; color: overviewRoot.pretreatmentFeedAvailable ? "green" : "#B0BEC5" }
                Text {
                    text: qsTr("大颗粒杂质过滤网")
                    font.pixelSize: 16
                    x: 285
                    y: 260
                }
            }

            Shape {
                id: complexPipe3
                anchors.fill: parent
                ShapePath {
                    strokeWidth: 12
                    strokeColor: overviewRoot.biochemPipeColor
                    startX: 360
                    startY: 200
                    fillColor: "transparent"
                    PathLine { x: 420; y: 200 }
                }
                Rectangle {
                    height: 150
                    width: 240
                    x: 425
                    y: 130
                    radius: 5
                    color: overviewRoot.pretreatmentFeedAvailable ? "#90A4AE" : "#CFD8DC"
                    Text {
                        text: qsTr("生物-化学综合处理系统")
                        anchors.centerIn: parent
                    }
                }
            }

            Shape {
                id: complexPipe4
                anchors.fill: parent
                ShapePath {
                    strokeWidth: 12
                    strokeColor: overviewRoot.advancedPipeColor
                    startX: 670
                    startY: 200
                    fillColor: "transparent"
                    PathLine { x: 730; y: 200 }
                }
                PipeValve {
                    id: overallValve2
                    isOpen: overviewRoot.transferToFacOpen
                    width: 20
                    height: 30
                    x: 690
                    y: 185
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.transferToFacOpen ? "关闭总览至纳滤反渗透联通阀" : "开启总览至纳滤反渗透联通阀")
                                        trashProcessBackend.toggleValve(10)
                                    }
                }
                Rectangle {
                    height: 150
                    width: 240
                    x: 735
                    y: 130
                    radius: 5
                    color: overviewRoot.transferToFacOpen ? "#DCE8F5" : "#ECEFF1"
                    Text {
                        text: qsTr("纳滤(NF)反渗透(RO)深度处理系统")
                        anchors.centerIn: parent
                    }
                }
            }

            Shape {
                id: complexPipe5
                anchors.fill: parent
                ShapePath {
                    strokeWidth: 12
                    strokeColor: overviewRoot.outletPipeColor
                    startX: 980
                    startY: 200
                    fillColor: "transparent"
                    PathLine { x: 1100; y: 200 }
                }
                PipeValve {
                    id: overallValve3
                    isOpen: overviewRoot.facOutletOpen
                    width: 20
                    height: 30
                    x: 1030
                    y: 185
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.facOutletOpen ? "关闭总览出水阀" : "开启总览出水阀")
                                        trashProcessBackend.toggleValve(14)
                                    }
                }
                Text {
                    text: qsTr("出水")
                    font.pixelSize: 19
                    x: 1120
                    y: 190
                }
            }
        }

        MonitorOverAllDashBorad {
            id: monitorTable
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 5
            tableData: overviewRoot.overallTableData
        }
    }
}
