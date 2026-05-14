import QtQuick 2.0
import QtQuick.Controls 2.12
import QtQuick.Shapes 1.12
import QtQuick.Layouts 1.12
import"../MonitorDataTable"
import "qrc:/SelfDesignedParts"
Rectangle {
    id: overviewRoot
    readonly property bool hasTrashProcessBackend: typeof trashProcessBackend !== "undefined" && trashProcessBackend !== null
    readonly property var processSnapshot: hasTrashProcessBackend ? trashProcessBackend.snapshot : ({})
    readonly property bool totalPowerOn: snapshotBool("totalPowerOn", true)
    readonly property bool trashZonePowerOn: totalPowerOn && snapshotBool("trashZonePowerOn", true)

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
//    width: 1600//
//    height: 937

    Layout.fillHeight: true
    Layout.fillWidth: true
//    anchors.fill: parent
    color: "grey" // 给个极浅的灰底色，区分上下区域，显得更高级

    // 引入垂直大布局，切分上下两部分
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20  // 界面四周留出 20px 边距，不那么拥挤
        spacing: 20          // 上下两部分间隔 20px
        Rectangle {
            id: flowDiagramArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 7
//            Layout.minimumHeight: 600
            color: "#FFFFFF"             // 流程图背景为纯白，和你的原图一致
            radius: 8
            border.color: "#E0E4E8"      // 加一个极细的边框，像一个卡片
            Shape{
                id:complexPipe0
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 8;
                    strokeColor: "blue"
                    startX: 330 /*+ waterTank1.width * 2*/;
                    startY: 5
                    fillColor: "transparent"
                    PathLine{
                        x: 330;
                        y: 180
                    }
                    PathLine{
                        x:275
                        y:180
                    }

                }
                Text {
                    text: qsTr("来自初处理水源")
                    x:300
                    y:50
                    rotation: -90
                }
                Arrow{
                    width: 10
                    height: 10
                    x:330
                    y:130
                    arrowColor: "blue"
                    rotation: 90
                }
            }//进水口--->水性反应池
            WaterTank {
                id:waterTank1
                x: 100; y: 100
                tankName: "PAC加药罐"
                maxLevel: 20
                tankHatColor: "green"
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("pacLevel", 10.0) * 0.2
            }
            WaterTank {
                id:waterTank2
                x: 100; y: 310
                tankName: "PAM加药罐"
                maxLevel: 20
                tankHatColor: "green"
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("pamLevel", 10.0) * 0.2
            }
            WaterTank {
                id:waterTank3
                x: 264; y: 205
                tankName: "水性调节池"
                maxLevel: 20
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("adjustTankLevel", 10.0) * 0.2
            }
            Shape{
                id:complexPipe13
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 4;
                    strokeColor: "grey"
                    startX: 238 /*+ waterTank1.width * 2*/;
                    startY: 255
                    fillColor: "transparent"
                    PathLine{
                        x: 238;
                        y: 320
                    }

                }
                Pump{
                    id:pump1
                    interactive: overviewRoot.trashZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump1Open", false)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump1Open", false) ? "关闭调节池潜水搅拌机" : "开启调节池潜水搅拌机")
                                       trashProcessBackend.togglePump(1)
                                   }
                    width: 38;
                    height: 50
                    x:220
                    y:320
                }
                Text {
                    anchors.top: pump1.bottom
                    anchors.horizontalCenter: pump1.horizontalCenter
                    text: qsTr("潜水搅拌机")
                    font.pixelSize: 13

                }
            }//水性调节池---->搅拌机
            WaterTank {
                id:waterTank4
                x: 390; y: 205
                tankName: "混凝沉淀池"
                maxLevel: 20
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("coagTankLevel", 10.0) * 0.2
            }//混凝沉淀池
            WaterTank {
                id:waterTank5
                x: 950; y: 130
                tankName: "一级缺氧池"
                maxLevel: 20
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("anoxic1Level", 2.0)
            }//一级缺氧池
            Shape{
                id:complexPipe8
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 8;
                    strokeColor: "yellow"
                    startX: 915 /*+ waterTank1.width * 2*/;
                    startY: 90
                    fillColor: "transparent"
                    PathLine{
                        x: 890;
                        y: 90
                    }
                    PathLine{
                        x:890
                        y:65
                    }

                }
                Pump{
                    id:pump2
                    interactive: overviewRoot.trashZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump2Open", false)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump2Open", false) ? "关闭一级缺氧池搅拌机" : "开启一级缺氧池搅拌机")
                                       trashProcessBackend.togglePump(2)
                                   }
                    width: 36
                    height: 48
                    x:875
                    y:40
                    Text {
                        text: qsTr("搅拌机")
                        anchors.left: pump2.right
                        anchors.top: pump2.top
                    }

                }
            }//一级缺氧池--->搅拌机
            WaterTank {
                id:waterTank6
                x: 1080; y: 130
                tankName: "一级好氧池"
                maxLevel: 20
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("aerobic1Level", 2.0)
            }//一级好氧池
            Shape{
                id:complexPipe9
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 8;
                    strokeColor: "yellow"
                    startX: 1045 /*+ waterTank1.width * 2*/;
                    startY: 90
                    fillColor: "transparent"
                    PathLine{
                        x: 1025;
                        y: 90
                    }
                    PathLine{
                        x:1025
                        y:65
                    }

                }
                Pump{
                    id:pump3
                    interactive: overviewRoot.trashZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump3Open", false)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump3Open", false) ? "关闭一级好氧池鼓风机" : "开启一级好氧池鼓风机")
                                       trashProcessBackend.togglePump(3)
                                   }
                    width: 36
                    height: 48
                    x:1010
                    y:40
                    Text {
                        text: qsTr("鼓风机")
                        anchors.left: pump3.right
                        anchors.top: pump3.top
                    }

                }
            }//一级好氧池--->鼓风机
            Shape{
                id:complexPipe10
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 8;
                    strokeColor: "purple"
                    startX: 1115 /*+ waterTank1.width * 2*/;
                    startY: 160
                    fillColor: "transparent"
                    PathLine{
                        x: 1130;
                        y: 160
                    }
                    PathLine{
                        x:1130
                        y:240
                    }
                    PathLine{
                        x:857
                        y:240
                    }
                    PathLine{
                        x:857
                        y:150
                    }
                    PathLine{
                        x:915
                        y:150
                    }

                }
                Pump{
                    id:pump4
                    interactive: overviewRoot.trashZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump4Open", false)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump4Open", false) ? "关闭硝化液回流泵" : "开启硝化液回流泵")
                                       trashProcessBackend.togglePump(4)
                                   }
                    width: 30
                    height: 40
                    x:950
                    y:225
                    Text {
                        text: qsTr("硝化液回流泵")
                        anchors.top:pump4.bottom
                    }
                }
                Arrow{
                    x:1080
                    y:230
                    arrowColor: "purple"
                    rotation: 180
                }
            }//一级好氧池--->一级缺氧池
            Shape{
                id:complexPipe1
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightgreen"
                    startX: 130 /*+ waterTank1.width * 2*/;
                    startY: 100
                    fillColor: "transparent"
                    PathLine{
                        x: 160;
                        y: 100
                    }
                    PathLine{
                        x: 160;
                        y: 180
                    }
                    PathLine{
                        x: 230;
                        y: 180
                    }
                }
                PipeValve{
                    id:trashStepValve1
                    isOpen: overviewRoot.snapshotBool("valve1Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve1Open", true) ? "关闭PAC加药阀" : "开启PAC加药阀")
                                        trashProcessBackend.toggleValve(1)
                                    }
                    x:190
                    y:168
                    width: 16
                    height: 24
                }
            }//PAC加药罐--->水性反应池

            Shape{
                id:complexPipe2
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightgreen"
                    startX: 130 /*+ waterTank1.width * 2*/;
                    startY: 310
                    fillColor: "transparent"
                    PathLine{
                        x: 160;
                        y: 310
                    }
                    PathLine{
                        x: 160;
                        y: 220
                    }
                    PathLine{
                        x: 230;
                        y: 220
                    }
                }
                PipeValve{
                    id:trashStepValve2
                    isOpen: overviewRoot.snapshotBool("valve2Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve2Open", true) ? "关闭PAM加药阀" : "开启PAM加药阀")
                                        trashProcessBackend.toggleValve(2)
                                    }
                    x:190
                    y:210
                    width: 16
                    height: 24
                }
            }//PAM加药罐 ---->水性反应池
            Shape{
                id:complexPipe3
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 294 /*+ waterTank1.width * 2*/;
                    startY: 205
                    fillColor: "transparent"
                    PathLine{
                        x: 360;
                        y: 205
                    }

                }
                PipeValve{
                    id:trashStepValve3
                    isOpen: overviewRoot.snapshotBool("valve3Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve3Open", true) ? "关闭调节池至混凝沉淀池阀门" : "开启调节池至混凝沉淀池阀门")
                                        trashProcessBackend.toggleValve(3)
                                    }
                    x:320
                    y:192
                    width: 16
                    height: 24
                }
            }
            Shape{
                id:complexPipe4
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 425 /*+ waterTank1.width * 2*/;
                    startY: 170
                    fillColor: "transparent"
                    PathLine{
                        x: 495;
                        y: 170
                    }

                }
                PipeValve{
                    id:trashStepValve4
                    isOpen: overviewRoot.snapshotBool("valve4Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve4Open", true) ? "关闭混凝沉淀池至加热器阀门" : "开启混凝沉淀池至加热器阀门")
                                        trashProcessBackend.toggleValve(4)
                                    }
                    x:460
                    y:160
                    width: 16
                    height: 24
                }
            }//混凝沉淀池---> 加热器
            WaterHeater{
                id:heater1
                deviceState: overviewRoot.snapshotInt("heaterState", 0)
                interactive: overviewRoot.hasTrashProcessBackend && overviewRoot.trashZonePowerOn
                autoToggleState: false
                onDeviceClicked: if (overviewRoot.hasTrashProcessBackend) {
                                     trashProcessBackend.appendOperationLog(overviewRoot.snapshotInt("heaterState", 0) === 1 ? "关闭进水加热器" : "开启进水加热器")
                                     trashProcessBackend.toggleHeater()
                                 }
                width: 160
                height: 80;
                x: 500
                y:130
            }//加热器
            Shape{
                id:complexPipe5
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 660 /*+ waterTank1.width * 2*/;
                    startY: 170
                    fillColor: "transparent"
                    PathLine{
                        x: 690;
                        y: 170
                    }
                    PathLine{
                        x: 690
                        y:220
                    }
                    PathLine{
                        x: 730
                        y:220
                    }

                }
                PipeValve{
                    id:trashStepValve5
                    isOpen: overviewRoot.snapshotBool("valve5Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve5Open", true) ? "关闭加热器至UASB阀门" : "开启加热器至UASB阀门")
                                        trashProcessBackend.toggleValve(5)
                                    }
                    x:698
                    y:208
                    width: 16
                    height: 24
                }
            }//加热器--->uasb反应器
            UasbCreator{
                id:uasb1
                deviceState: overviewRoot.snapshotInt("uasbState", 0)
                interactive: overviewRoot.hasTrashProcessBackend && overviewRoot.trashZonePowerOn
                autoToggleState: false
                onDeviceClicked: if (overviewRoot.hasTrashProcessBackend) {
                                     trashProcessBackend.appendOperationLog(overviewRoot.snapshotInt("uasbState", 0) === 1 ? "关闭UASB反应器" : "开启UASB反应器")
                                     trashProcessBackend.toggleUasb()
                                 }
                width: 100
                height: 200
                x:730
                y:80
            }
            Shape{
                id:complexPipe6
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 835 /*+ waterTank1.width * 2*/;
                    startY: 130
                    fillColor: "transparent"
                    PathLine{
                        x: 915;
                        y: 130
                    }

                }
                PipeValve{
                    id:trashStepValve6
                    isOpen: overviewRoot.snapshotBool("valve6Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve6Open", true) ? "关闭UASB至一级缺氧池阀门" : "开启UASB至一级缺氧池阀门")
                                        trashProcessBackend.toggleValve(6)
                                    }
                    x:880
                    y:120
                    width: 16
                    height: 24
                }
            }//usba反应器--->一级缺氧池
            Shape{
                id:complexPipe7
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 985 /*+ waterTank1.width * 2*/;
                    startY: 130
                    fillColor: "transparent"
                    PathLine{
                        x: 1045;
                        y: 130
                    }

                }
            }//一级缺氧池--->一级好氧池
            Shape{
                id:complexPipe11
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 1115 /*+ waterTank1.width * 2*/;
                    startY: 90
                    fillColor: "transparent"
                    PathLine{
                        x: 1150;
                        y: 90
                    }
                    PathLine{
                        x:1150
                        y:330
                    }
                    PathLine{
                        x:440
                        y:330
                    }
                    PathLine{
                        x:440
                        y:390
                    }
                    PathLine{
                        x:480
                        y:390
                    }

                }
                Pump{
                    id:pump5
                    interactive: overviewRoot.trashZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump5Open", false)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump5Open", false) ? "关闭自吸泵" : "开启自吸泵")
                                       trashProcessBackend.togglePump(5)
                                   }
                    width: 36
                    height: 48
                    x:850
                    y:305
                    Text {
                        text: qsTr("自吸泵")
                        anchors.left: pump5.right
                        anchors.top: pump5.top
                    }

                }
            }//一级好氧池--->二级缺氧池
            WaterTank {
                id:waterTank7
                x: 500; y: 400
                tankName: "二级缺氧池"
                maxLevel: 20
                tankHatColor: "blue"
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("anoxic2Level", 2.0)
            }//二级缺氧池
            Shape{
                id:complexPipe12
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 535 /*+ waterTank1.width * 2*/;
                    startY: 390
                    fillColor: "transparent"
                    PathLine{
                        x: 665;
                        y: 390
                    }

                }
            }//一级缺氧池--->一级好氧池
            WaterTank {
                id:waterTank8
                x: 680; y: 400
                tankName: "二级好氧池"
                maxLevel: 20
                tankHatColor: "blue"
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("aerobic2Level", 2.0)
            }//二级好氧池
            WaterTank {
                id:waterTank9
                x: 680; y: 530
                tankName: "碳源加料罐"
                maxLevel: 20
                tankHatColor: "green"
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("carbonLevel", 10.0) * 0.2
            }//碳源加料罐
            Shape{
                id:complexPipe14
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightgreen"
                    startX: 645 /*+ waterTank1.width * 2*/;
                    startY: 530
                    fillColor: "transparent"
                    PathLine{
                        x: 570;
                        y: 530
                    }
                    PathLine{
                        x:570
                        y:430
                    }
                    PathLine{
                        x:645
                        y:430
                    }

                }
                PipeValve{
                    id:trashStepValve7
                    isOpen: overviewRoot.snapshotBool("valve7Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve7Open", true) ? "关闭碳源加料阀" : "开启碳源加料阀")
                                        trashProcessBackend.toggleValve(7)
                                    }
                    width: 20
                    height: 24
                    x:600
                    y:518
                }
            }//碳源加料罐--->二级好氧池
            Shape{
                id:complexPipe15
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 715 /*+ waterTank1.width * 2*/;
                    startY: 400
                    fillColor: "transparent"
                    PathLine{
                        x: 750;
                        y: 400
                    }
                    PathLine{
                        x:750
                        y:500
                    }
                    PathLine{
                        x:830
                        y:500
                    }

                }
                PipeValve{
                    id:trashStepValve8
                    isOpen: overviewRoot.snapshotBool("valve8Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve8Open", true) ? "关闭二级好氧池至MBR阀门" : "开启二级好氧池至MBR阀门")
                                        trashProcessBackend.toggleValve(8)
                                    }
                    width: 20
                    height: 24
                    x:780
                    y:490
                }
            }//二级好氧池---->mbr过滤膜
            Shape{
                id:complexPipe16
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightgreen"
                    startX: 715 /*+ waterTank1.width * 2*/;
                    startY: 370
                    fillColor: "transparent"
                    PathLine{
                        x: 1020;
                        y: 370
                    }

                }
                Pump{
                    id:pump6
                    interactive: overviewRoot.trashZonePowerOn
                    isOpen: overviewRoot.snapshotBool("pump6Open", false)
                    onPumpClicked: if (overviewRoot.hasTrashProcessBackend) {
                                       trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("pump6Open", false) ? "关闭供氧泵" : "开启供氧泵")
                                       trashProcessBackend.togglePump(6)
                                   }
                    width: 36
                    height: 48
                    x:1030
                    y:355
                    Text {
                        text: qsTr("供氧泵")
                        anchors.left: pump6.right
                    }
                }

            }//鼓风机--->二级好氧池
            Shape{
                id:complexPipe17
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightgreen"
                    startX: 955 /*+ waterTank1.width * 2*/;
                    startY: 400
                    fillColor: "transparent"
                    PathLine{
                        x: 1000;
                        y: 400
                    }
                    PathLine{
                        x:1000
                        y:370
                    }

                }

            }//鼓风机---->mbr过滤膜
            MbrReactor{
                id:mbrReactor1
                deviceState: overviewRoot.snapshotInt("mbrState", 0)
                interactive: overviewRoot.hasTrashProcessBackend && overviewRoot.trashZonePowerOn
                autoToggleState: false
                onDeviceClicked: if (overviewRoot.hasTrashProcessBackend) {
                                     trashProcessBackend.appendOperationLog(overviewRoot.snapshotInt("mbrState", 0) === 1 ? "关闭MBR反应器" : "开启MBR反应器")
                                     trashProcessBackend.toggleMbr()
                                 }
                width: 120
                height: 220
                x:830
                y:380
            }
            Shape{
                id:complexPipe18
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 955 /*+ waterTank1.width * 2*/;
                    startY: 450
                    fillColor: "transparent"
                    PathLine{
                        x: 1065;
                        y: 450
                    }

                }
                PipeValve{
                    id:trashStepValve9
                    isOpen: overviewRoot.snapshotBool("valve9Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve9Open", true) ? "关闭MBR至清水池阀门" : "开启MBR至清水池阀门")
                                        trashProcessBackend.toggleValve(9)
                                    }
                    width: 20
                    height: 26
                    x:1000
                    y:438
                }

            }//mbr过滤膜---->清水槽
            WaterTank {
                id:waterTank10
                x: 1080; y: 490
                tankName: "清水槽"
                maxLevel: 20
                tankHatColor: "blue"
                liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
                currentLevel: overviewRoot.snapshotNumber("clearWaterLevel", 10.0) * 0.2
            }//碳源加料罐
            Shape{
                id:complexPipe19
                anchors.fill: parent
                anchors.rightMargin: 0
                anchors.bottomMargin: 0
                anchors.leftMargin: 0
                anchors.topMargin: 0
                ShapePath{
                    strokeWidth: 12;
                    strokeColor: "lightblue"
                    startX: 1115 /*+ waterTank1.width * 2*/;
                    startY: 490
                    fillColor: "transparent"
                    PathLine{
                        x: 1180;
                        y: 490
                    }

                }
                PipeValve{
                    id:trashStepValve10
                    isOpen: overviewRoot.snapshotBool("valve10Open", true)
                    onValveClicked: if (overviewRoot.hasTrashProcessBackend) {
                                        trashProcessBackend.appendOperationLog(overviewRoot.snapshotBool("valve10Open", true) ? "关闭清水池至纳滤反渗透系统阀门" : "开启清水池至纳滤反渗透系统阀门")
                                        trashProcessBackend.toggleValve(10)
                                    }
                    width: 16
                    height: 24
                    x:1130
                    y:478
                }
                Text {
                    text: qsTr("至纳滤(NF)反渗透(RO)系统处理")
                    font.pixelSize: 19
                    x:1185
                    y:480
                }

            }//清水槽---->出水口
        }
        Rectangle{
            id:dataShowingArea
            Layout.fillHeight: true
            Layout.preferredHeight: 3
            Layout.fillWidth: true
            color: "transparent"
            RowLayout {
                    anchors.fill: parent // 填满外层的 dataShowingArea
                    spacing: 3          // 模块间的间距
                    // 第一个模块：预处理与加药区
                    PreTreatmentData {
                        id: preTreatmentData1
                        pacLevel: overviewRoot.snapshotNumber("pacLevel", 15.5)
                        pamLevel: overviewRoot.snapshotNumber("pamLevel", 65.0)
                        adjustTankLevel: overviewRoot.snapshotNumber("adjustTankLevel", 45.2)
                        coagTankLevel: overviewRoot.snapshotNumber("coagTankLevel", 50.5)
                        inletPH: overviewRoot.snapshotNumber("inletPH", 8.2)
                        Layout.fillHeight: true
                        Layout.fillWidth: false // 禁止自动拉伸，手动控制比例
                        Layout.preferredWidth: parent.width * 0.25 // 占据总宽度的 25% (1/4)
                    }
                    UasbHeatingData{
                        id:uasbHeatingData1
                        heaterOutletTemp: overviewRoot.snapshotNumber("heaterOutletTemp", 35.5)
                        uasbInternalTemp: overviewRoot.snapshotNumber("uasbInternalTemp", 35.2)
                        uasbPH: overviewRoot.snapshotNumber("uasbPH", 7.1)
                        biogasFlow: overviewRoot.snapshotNumber("biogasFlow", 12.5)
                        biogasPressure: overviewRoot.snapshotNumber("biogasPressure", 2.8)
                        Layout.fillHeight: true
                        Layout.fillWidth: false
                        Layout.preferredWidth: parent.width * 0.25
                    }
                    AoNitrigenData{
                        id:aoNitrigenData1
                        anoxic1_DO: overviewRoot.snapshotNumber("anoxic1_DO", 0.35)
                        aerobic1_DO: overviewRoot.snapshotNumber("aerobic1_DO", 2.5)
                        anoxic2_DO: overviewRoot.snapshotNumber("anoxic2_DO", 0.42)
                        aerobic2_DO: overviewRoot.snapshotNumber("aerobic2_DO", 2.1)
                        returnFlow: overviewRoot.snapshotNumber("returnFlow", 120.5)
                        carbonLevel: overviewRoot.snapshotNumber("carbonLevel", 65.0)
                        Layout.fillHeight: true
                        Layout.fillWidth: false
                        Layout.preferredWidth:  parent.width * 0.25
                    }
                    MbrBranceData{
                        id:mbrBranceData1
                        mbrLevel: overviewRoot.snapshotNumber("mbrLevel", 85.0)
                        mlssValue: overviewRoot.snapshotNumber("mlssValue", 12000)
                        scourAirFlow: overviewRoot.snapshotNumber("scourAirFlow", 150.5)
                        scourAirPress: overviewRoot.snapshotNumber("scourAirPress", 45.2)
                        permeateFlow: overviewRoot.snapshotNumber("permeateFlow", 35.2)
                        suctionPressure: overviewRoot.snapshotNumber("suctionPressure", -0.025)
                        clearWaterLevel: overviewRoot.snapshotNumber("clearWaterLevel", 40.0)
                        Layout.fillHeight: true
                        Layout.fillWidth: false
                        Layout.preferredWidth:  parent.width * 0.25
                    }

                }

        }
    }
}
