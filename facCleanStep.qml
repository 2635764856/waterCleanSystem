import QtQuick 2.0
import QtQuick.Controls 2.12
import QtQuick.Shapes 1.12
Item {
//    Rectangle{
//        anchors.fill: parent
//        color: "blue"
//        z:-1
//    }
    LightGenerator{
        id:lightGenerator1
        width: 100
        height: 180
        x: 80
        y: 80
    }
    Shape{
        id:complexPipe1
        anchors.fill: parent
        anchors.rightMargin: 0
        anchors.bottomMargin: 0
        anchors.leftMargin: 0
        anchors.topMargin: 0
        ShapePath{
            strokeWidth: 12;
            strokeColor: "lightblue"
            startX: 35 /*+ waterTank1.width * 2*/;
            startY: 50
            fillColor: "transparent"
            PathLine{
                x: 35;
                y: 150
            }
            PathLine{
                x: 75;
                y: 150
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
    Shape{
        id:complexPipe2
        anchors.fill: parent
        anchors.rightMargin: 0
        anchors.bottomMargin: 0
        anchors.leftMargin: 0
        anchors.topMargin: 0
        ShapePath{
            strokeWidth: 12;
            strokeColor: "lightblue"
            startX: 185 /*+ waterTank1.width * 2*/;
            startY: 150
            fillColor: "transparent"
            PathLine{
                x: 290;
                y: 150
            }

        }
    }
    IronCarbonTower{
        id:ironCarbonTower1
        width: 100
        height: 180
        x:290
        y:80
    }
    Shape{
        id:complexPipe3
        anchors.fill: parent
        anchors.rightMargin: 0
        anchors.bottomMargin: 0
        anchors.leftMargin: 0
        anchors.topMargin: 0
        ShapePath{
            strokeWidth: 6;
            strokeColor: "lightblue"
            startX: 287 /*+ waterTank1.width * 2*/;
            startY: 200
            fillColor: "transparent"
            PathLine{
                x: 230;
                y: 200
            }
            PathLine{
                x: 230;
                y: 260
            }

        }
    }
    Batterry{
        id:batterry1
        width: 50
        height: 60
        x:210
        y:260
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
            startX: 395 /*+ waterTank1.width * 2*/;
            startY: 150
            fillColor: "transparent"
            PathLine{
                x: 550;
                y: 150
            }


        }
    }
    WaterTank {
        id:waterTank1
        x: 550; y: 150
        tankName: "水性反应池"
        maxLevel: 20
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
    }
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
            startX: 515 /*+ waterTank1.width * 2*/;
            startY: 175
            fillColor: "transparent"
            PathLine{
                x: 450;
                y: 175
            }
            PathLine{
                x: 450;
                y: 300
            }
            PathLine{
                x: 550;
                y: 300
            }

        }
    }
    WaterTank {
        id:waterTank2
        x: 550; y: 300
        tankName: "酸性溶液池"
        maxLevel: 20
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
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
            startX: 585 /*+ waterTank1.width * 2*/;
            startY: 150
            fillColor: "transparent"
            PathLine{
                x: 680;
                y: 150
            }
        }
    }
    UasbCreator{
        id:uasbCreator1
        width: 100
        height: 180
        x:680
        y:75
    }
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
            startX: 785 /*+ waterTank1.width * 2*/;
            startY: 150
            fillColor: "transparent"
            PathLine{
                x: 880;
                y: 150
            }
        }
    }
    WaterTank {
        id:waterTank3
        x: 880; y: 150
        tankName: "缺氧池"
        maxLevel: 20
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
    }
    Shape{
        id:complexPipe8
        anchors.fill: parent
        anchors.rightMargin: 0
        anchors.bottomMargin: 0
        anchors.leftMargin: 0
        anchors.topMargin: 0
        ShapePath{
            strokeWidth: 12;
            strokeColor: "lightblue"
            startX: 915 /*+ waterTank1.width * 2*/;
            startY: 150
            fillColor: "transparent"
            PathLine{
                x: 1000;
                y: 150
            }
        }
    }
    WaterTank {
        id:waterTank4
        x: 1000; y: 150
        tankName: "好氧池"
        maxLevel: 20
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
    }
    Shape{
        id:complexPipe9
        anchors.fill: parent
        anchors.rightMargin: 0
        anchors.bottomMargin: 0
        anchors.leftMargin: 0
        anchors.topMargin: 0
        ShapePath{
            strokeWidth: 12;
            strokeColor: "lightblue"
            startX: 1035 /*+ waterTank1.width * 2*/;
            startY: 150
            fillColor: "transparent"
            PathLine{
                x: 1080;
                y: 150
            }
        }
    }
    MbrReactor{
        id:mbrReactor1
        width:120
        height: 180
        x:1080
        y:50
    }
    Shape{
        id:complexPipe10
        anchors.fill: parent
        anchors.rightMargin: 0
        anchors.bottomMargin: 0
        anchors.leftMargin: 0
        anchors.topMargin: 0
        ShapePath{
            strokeWidth: 12;
            strokeColor: "lightblue"
            startX: 1205 /*+ waterTank1.width * 2*/;
            startY: 150
            fillColor: "transparent"
            PathLine{
                x: 1290;
                y: 150
            }
        }
    }
    WaterTank {
        id:waterTank5
        x: 1290; y: 150
        tankName: "清水池"
        maxLevel: 20
        liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
        currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/2.0;
    }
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
            startX: 1325 /*+ waterTank1.width * 2*/;
            startY: 150
            fillColor: "transparent"
            PathLine{
                x: 1370;
                y: 150
            }
        }
        Text {
            text: qsTr("出水")
            font.pixelSize: 19
            color: "black"
            x:1380
            y:140
        }
    }
}
