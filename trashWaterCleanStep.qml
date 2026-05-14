import QtQuick 2.0
import QtQuick.Controls 2.12
import QtQuick.Shapes 1.12
Item {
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
            startY: 0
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
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
    }
    WaterTank {
        id:waterTank2
        x: 100; y: 310
        tankName: "PAM加药罐"
        maxLevel: 20
        tankHatColor: "green"
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
    }
    WaterTank {
        id:waterTank3
        x: 264; y: 205
        tankName: "水性调节池"
        maxLevel: 20
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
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
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
    }//混凝沉淀池
    WaterTank {
        id:waterTank5
        x: 950; y: 130
        tankName: "一级缺氧池"
        maxLevel: 20
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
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
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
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
            x:460
            y:160
            width: 16
            height: 24
        }
    }//混凝沉淀池---> 加热器
    WaterHeater{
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
            x:320
            y:192
            width: 16
            height: 24
        }
    }//加热器--->uasb反应器
    UasbCreator{
        id:uasb1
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
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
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
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
    }//二级好氧池
    WaterTank {
        id:waterTank9
        x: 680; y: 530
        tankName: "碳源加料罐"
        maxLevel: 20
        tankHatColor: "green"
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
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
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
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
            width: 16
            height: 24
            x:1130
            y:478
        }
        Text {
            text: qsTr("出水口")
            font.pixelSize: 19
            x:1185
            y:480
        }

    }//清水槽---->出水口

}
