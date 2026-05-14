import QtQuick 2.0
import QtQuick.Controls 2.12
import QtQuick.Shapes 1.12
import QtQuick.Layouts 1.12
import QtQml 2.12
import "qrc:/SelfDesignedParts"
import "../MonitorDataTable"
Rectangle {
    id: overviewRoot
    readonly property bool hasTrashProcessBackend: typeof trashProcessBackend !== "undefined" && trashProcessBackend !== null
    readonly property var processSnapshot: hasTrashProcessBackend ? trashProcessBackend.snapshot : ({})
    readonly property bool totalPowerOn: snapshotBool("totalPowerOn", true)
    readonly property bool facZonePowerOn: totalPowerOn && snapshotBool("facZonePowerOn", true)
    readonly property bool sharedInletOpen: snapshotBool("valve10Open", true)
    readonly property color sharedInletPipeColor: sharedInletOpen ? "blue" : "#9E9E9E"
    readonly property color sharedMainPipeColor: sharedInletOpen ? "lightblue" : "#B0BEC5"
    readonly property color sharedRejectPipeColor: sharedInletOpen ? "purple" : "#B0BEC5"

    // 从后台快照读取数值型指标。
    function snapshotNumber(key, fallbackValue) {
        var value = processSnapshot[key]
        var parsedValue = Number(value)
        return value === undefined || isNaN(parsedValue) ? fallbackValue : parsedValue
    }

    // 从后台快照读取布尔型状态，并兼容字符串值。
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

    // 从后台快照读取整型设备状态枚举。
    function snapshotInt(key, fallbackValue) {
        var value = processSnapshot[key]
        var parsedValue = Number(value)
        return value === undefined || isNaN(parsedValue) ? fallbackValue : Math.round(parsedValue)
    }
//    width: 1600// 测试用，实际大小由你的 C++ QQuickWidget 控制
//    height: 937
    Layout.fillHeight: true
    Layout.fillWidth: true
    color: "grey" // 给个极浅的灰底色，区分上下区域，显得更高级

    // 引入垂直大布局，切分上下两部分
    ColumnLayout {
        anchors.fill: parent
//        Layout.fillHeight: true
//        Layout.fillWidth: true
        anchors.margins: 20  // 界面四周留出 20px 边距，不那么拥挤
        spacing: 20          // 上下两部分间隔 20px

        Rectangle {
            id: flowDiagramArea
            Layout.fillWidth: true
            Layout.fillHeight:  true
            Layout.preferredHeight: 5
//            Layout.preferredHeight: 400  //  重点：给你的流程图留出固定的舒适高度，防止被挤压
//            Layout.minimumHeight: 300    // 即使窗口缩小，最少也要保留 300 高度

            color: "#FFFFFF"             // 流程图背景为纯白，和你的原图一致
            radius: 8
            border.color: "#E0E4E8"      // 加一个极细的边框，像一个卡片

            Shape{
                id:complexPipe1
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedInletPipeColor
                    startX: 35 /*+ waterTank1.width * 2*/;
                    startY: 50
                    fillColor: "transparent"
                    PathLine{
                        x: 200;
                        y: 50
                    }
                    PathLine{
                        x: 200;
                        y: 140
                    }
                    PathLine{
                        x:230
                        y:140
                    }

                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:235
                    y:60
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:245
                    y:60
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:255
                    y:60
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:265
                    y:60
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:275
                    y:60
                }

                Text {
                    x: 25
                    y: 25
                    text: qsTr("自生物-化学处理部分出水")
                    font.pixelSize: 18
                    color: "black"
                }
                PipeValve{
                    id:facSharedInletValve
                    isOpen: overviewRoot.sharedInletOpen
                    x:120
                    y:38
                    width: 16
                    height: 24
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.sharedInletOpen ? "关闭纳滤反渗透系统进水阀" : "开启纳滤反渗透系统进水阀")
                                        trashProcessBackend.toggleValve(10)
                                    }
                }
                Text {
                    text: qsTr("过滤膜")
                    font.pixelSize: 19
                    x:230
                    y:170
                }
            }//进水口--->纳滤膜
            Shape{
                id:complexPipe2
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedInletPipeColor
                    startX: 287 /*+ waterTank1.width * 2*/;
                    startY: 140
                    fillColor: "transparent"
                    PathLine{
                        x: 320;
                        y: 140
                    }
                    PathLine{
                        x: 320;
                        y: 170
                    }
                    PathLine{
                        x: 480;
                        y: 170
                    }
                    PathLine{
                        x: 480;
                        y: 150
                    }

                }
                Pump{
                    id:facPump1
                    interactive: overviewRoot.facZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump7Open", true)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump7Open", true) ? "关闭纳滤系统自吸泵" : "开启纳滤系统自吸泵")
                                       trashProcessBackend.togglePump(7)
                                   }
                    width: 40
                    height: 40
                    x:380
                    y:125
                    Text {
                        text: qsTr("自吸泵")
                        anchors.right: facPump1.left
                        anchors.top: facPump1.top
                        font.pixelSize: 16
                    }
                }
                MidLayer{
                        id:midlayer1
                        deviceState: overviewRoot.snapshotInt("facMembraneState", 0)
                        interactive: overviewRoot.hasTrashProcessBackend && overviewRoot.facZonePowerOn
                        autoToggleState: false
                        onDeviceClicked: if (overviewRoot.hasTrashProcessBackend) {
                                             trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("facMembraneEnabled", true) ? "关闭纳滤膜组件" : "开启纳滤膜组件")
                                             trashProcessBackend.toggleFacMembrane()
                                         }
                        width: 80
                        height: 120
                        x:440
                        y:40
                }//纳滤膜

            }//进水口--->纳滤膜
            Shape{
                id:complexPipe3
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedMainPipeColor
                    startX: 480 /*+ waterTank1.width * 2*/;
                    startY: 35
                    fillColor: "transparent"
                    PathLine{
                        x: 480;
                        y: 30
                    }
                    PathLine{
                        x: 550;
                        y: 30
                    }
                    PathLine{
                        x:550
                        y:200
                    }
                    PathLine{
                        x:650
                        y:200
                    }


                }
                Pump{
                    id:facPump2
                    interactive: overviewRoot.facZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump8Open", true)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump8Open", true) ? "关闭高压泵" : "开启高压泵")
                                       trashProcessBackend.togglePump(8)
                                   }
                    width: 40
                    height: 40
                    x:600
                    y:155
                    Text {
                        text: qsTr("高压泵")
                        anchors.top: facPump2.top
                        anchors.right : facPump2.left
                        font.pixelSize: 16
                    }
                }
                IronCarbonTower{
                    id:facIronCarbonTower1
                    deviceState: overviewRoot.snapshotInt("facTowerState", 0)
                    interactive: overviewRoot.hasTrashProcessBackend && overviewRoot.facZonePowerOn
                    autoToggleState: false
                    onDeviceClicked: if (overviewRoot.hasTrashProcessBackend) {
                                         trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("facTowerEnabled", true) ? "关闭铁碳塔" : "开启铁碳塔")
                                         trashProcessBackend.toggleFacTower()
                                     }
                    width: 100
                    height: 180
                    x:657
                    y:60
                }

            }//纳滤膜--->铁碳塔
            Shape{
                id:complexPipe4
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedRejectPipeColor
                    startX: 520 /*+ waterTank1.width * 2*/;
                    startY: 130
                    fillColor: "transparent"
                    PathLine{
                        x: 530;
                        y: 130
                    }
                    PathLine{
                        x: 530;
                        y: 260
                    }
                    PathLine{
                        x: 400;
                        y: 260
                    }


                }
                WaterTank{
                    id:facWaterTank2
                    x:400
                    y:260
                    tankHatColor:"green"
                    tankName: "回流硝化液暂存罐"
                    maxLevel: 100
                    currentLevel: overviewRoot.snapshotNumber("facRecycleTankLevel", 40.12)
                }
                PipeValve{
                    id:facValve2
                    isOpen: overviewRoot.snapshotBool("valve11Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve11Open", true) ? "关闭回流硝化液阀门" : "开启回流硝化液阀门")
                                        trashProcessBackend.toggleValve(11)
                                    }
                    width: 15
                    height: 30
                    x:523
                    y:200
                }
                Arrow{
                    width: 20
                    height: 20
                    x:520
                    y:160
                    rotation: 90
                }
            }//纳滤膜--->浓缩液回流罐
            Shape{
                id:complexPipe6
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedRejectPipeColor
                    startX: 760 /*+ waterTank1.width * 2*/;
                    startY: 180
                    fillColor: "transparent"
                    PathLine{
                        x: 790;
                        y: 180
                    }
                    PathLine{
                        x: 790;
                        y: 260
                    }
                    PathLine{
                        x:520
                        y:260
                    }


                }
                PipeValve{
                    id:facValve1
                    isOpen: overviewRoot.snapshotBool("valve12Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve12Open", true) ? "关闭浓缩液回流阀门" : "开启浓缩液回流阀门")
                                        trashProcessBackend.toggleValve(12)
                                    }
                    width: 15
                    height: 30
                    x:640
                    y:245

                }
                Arrow{
                    width: 20
                    height: 20
                    x:700
                    y:250
                    rotation: 180
                }
            }//铁碳塔--->浓缩液回流罐
            Shape{
                id:complexPipe5
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedRejectPipeColor
                    startX: 365 /*+ waterTank1.width * 2*/;
                    startY: 260
                    fillColor: "transparent"
                    PathLine{
                        x: 320;
                        y: 260
                    }
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:270
                    y:200
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:310
                    y:200
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:300
                    y:200
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:290
                    y:200
                }
                Rectangle{
                    width: 5
                    height: 100
                    color: "green"
                    x:280
                    y:200
                }
                Text {
                    text: qsTr("浓缩液单滤膜")
                    x:230
                    y:320
                    font.pixelSize: 16
                }

            }//硝化浓缩液暂存--->单滤膜
            Shape{
                id:complexPipe7
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "purple"
                    startX: 270 /*+ waterTank1.width * 2*/;
                    startY: 260
                    fillColor: "transparent"
                    PathLine{
                        x: 160;
                        y: 260
                    }
                    PathLine{
                        x: 160
                        y: 230
                    }
                    PathLine{
                        x: 150
                        y: 230
                    }
                }
                WaterTank{
                    tankName: "硝化浓缩液罐"
                    tankHatColor: "green"
                    maxLevel: 100
                    currentLevel: overviewRoot.snapshotNumber("facConcentrateTankLevel", 69.94)
                    x:115
                    y:230
                }
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightgreen"
                    startX: 150 /*+ waterTank1.width * 2*/;
                    startY: 200
                    fillColor: "transparent"
                    PathLine{
                        x: 200;
                        y: 200
                    }
                    PathLine{
                        x: 200
                        y: 145
                    }

                }
                Pump{
                    id:facPump3
                    interactive: overviewRoot.facZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump9Open", true)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump9Open", true) ? "关闭浓缩液回流泵" : "开启浓缩液回流泵")
                                       trashProcessBackend.togglePump(9)
                                   }
                    width: 30
                    height: 30
                    x:170
                    y:180
                }
            }//单滤膜--->硝化浓缩液罐 --->过滤膜
            Shape{
                id:complexPipe8
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedMainPipeColor
                    startX: 760 /*+ waterTank1.width * 2*/;
                    startY: 130
                    fillColor: "transparent"
                    PathLine{
                        x: 950;
                        y: 130
                    }

                }
                WaterTank{
                    id:facWaterTank3
                    maxLevel: 200
                    currentLevel: overviewRoot.snapshotNumber("facProductTankLevel", 103.12)
                    tankHatColor: "blue"
                    tankName: "清水池"
                    x:950
                    y:130
                }
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedMainPipeColor
                    startX: 980 /*+ waterTank1.width * 2*/;
                    startY: 160
                    fillColor: "transparent"
                    PathLine{
                        x: 1010;
                        y: 160
                    }
                    PathLine{
                        x:1010
                        y:360
                    }
                    PathLine{
                        x:15
                        y:360
                    }
                    PathLine{
                        x:15
                        y:90
                    }
                    PathLine{
                        x:190
                        y:90
                    }
                }
                PipeValve{
                    id:facValve3
                    isOpen: overviewRoot.snapshotBool("valve13Open", false)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve13Open", false) ? "关闭回洗支路阀门" : "开启回洗支路阀门")
                                        trashProcessBackend.toggleValve(13)
                                    }
                    width: 15
                    height: 30
                    x:800
                    y:345
                }
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: overviewRoot.sharedMainPipeColor
                    startX: 980 /*+ waterTank1.width * 2*/;
                    startY: 130
                    fillColor: "transparent"
                    PathLine{
                        x: 1120;
                        y: 130
                    }

                }
                PipeValve{
                    id:facValve4
                    isOpen: overviewRoot.snapshotBool("valve14Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve14Open", true) ? "关闭纳滤反渗透系统出水阀" : "开启纳滤反渗透系统出水阀")
                                        trashProcessBackend.toggleValve(14)
                                    }
                    width: 15
                    height: 30
                    x:1060
                    y:115
                }
                Text {
                    text: qsTr("出水")
                    x:1130
                    y:120
                    font.pixelSize: 16
                }
            }//铁碳塔--->清水池
        }
        Rectangle{
            id:dataMonitorArea
            Layout.fillWidth: true
            Layout.fillHeight : true
            Layout.preferredHeight: 5
//            Layout.preferredHeight: 400  //  重点：给你的流程图留出固定的舒适高度，防止被挤压
//            Layout.minimumHeight: 300    // 即使窗口缩小，最少也要保留 300 高度
            color: "#FFFFFF"             // 流程图背景为纯白，和你的原图一致
            radius: 8
            border.color: "#E0E4E8"
            RowLayout {
                   anchors.fill: parent
                   anchors.margins: 10
                   spacing: 15
                   FacWaterInData {
                       id: facWaterIndata1
                       feedPrePressure: overviewRoot.snapshotNumber("facFeedPrePressure", 0.12)
                       feedPostPressure: overviewRoot.snapshotNumber("facFeedPostPressure", 1.85)
                       feedFlow: overviewRoot.snapshotNumber("facFeedFlow", 45.0)
                       feedConductivity: overviewRoot.snapshotNumber("facFeedConductivity", 1250.0)
                       permeateFlow: overviewRoot.snapshotNumber("facPermeateFlow", 33.5)
                       permeateConductivity: overviewRoot.snapshotNumber("facPermeateConductivity", 45.0)
                       concentrateFlow: overviewRoot.snapshotNumber("facConcentrateFlow", 11.5)
                       concentratePressure: overviewRoot.snapshotNumber("facConcentratePressure", 1.65)
                       Layout.fillHeight: true
                       Layout.preferredWidth: parent.width * 0.33 // 占据父容器 1/3 宽度
                       Layout.fillWidth: false
                   }
                   FacWaterDuringData{
                       id:facWaterDuringData1
                       hpPumpPrePressure: overviewRoot.snapshotNumber("facHpPumpPrePressure", 0.15)
                       hpPumpPostPressure: overviewRoot.snapshotNumber("facHpPumpPostPressure", 2.85)
                       towerInletPH: overviewRoot.snapshotNumber("facTowerInletPH", 3.5)
                       towerOutletORP: overviewRoot.snapshotNumber("facTowerOutletORP", 280)
                       Layout.fillHeight: true
                       Layout.fillWidth: false
                       Layout.preferredWidth: parent.width * 0.33
                   }
                   FacWaterOutData{
                       id:facWaterOutData1
                       cleanWaterLevel: overviewRoot.snapshotNumber("facProductTankLevel", 103.12) / 2
                       recycleTankLevel: overviewRoot.snapshotNumber("facRecycleTankLevel", 40.2)
                       concentrateTankLevel: overviewRoot.snapshotNumber("facConcentrateTankLevel", 69.9)
                       filterPrePress: overviewRoot.snapshotNumber("facFilterPrePress", 0.25)
                       filterPostPress: overviewRoot.snapshotNumber("facFilterPostPress", 0.15)
                       totalFlowRate: overviewRoot.snapshotNumber("facTotalFlowRate", 35.5)
                       totalFlowAcc: overviewRoot.snapshotNumber("facTotalFlowAcc", 12540.0)
                       outflowCOD: overviewRoot.snapshotNumber("facOutflowCOD", 42.5)
                       outflowNH3N: overviewRoot.snapshotNumber("facOutflowNH3N", 8.2)
                       Layout.fillHeight: true
                       Layout.fillWidth: true
                   }


               }

        }
    }
}
