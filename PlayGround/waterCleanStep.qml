import QtQuick 2.0
import QtQuick.Shapes 1.12
import QtQuick.Controls 2.12
import QtQml 2.12
import QtCharts 2.3
import "qrc:/SelfDesignedParts"
Rectangle {
    width: 1980
    height: 1080
    WaterTank {
           id:waterTank1
           x: 100; y: 80
           tankName: "沉淀池"//
           tankHatColor: "blue"
           maxLevel: 2.5
           liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
           currentLevel: /*Backend.height > maxLevel ? 2.5 : Backend.height*/1.5;
       }

//       WaterTank {
//           id:waterTank2
//           x: 100; y: 310
//           tankName: "酸液池"
//           maxLevel: 2.0
//           liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
//           currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/1.0;
//       }
       WaterTank {
           id:waterTank3
           x: 380; y: 220
           tankName: "水解液池"
           maxLevel: 2.0
           liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
           currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/0.0;
       }
       WaterTank {
           id:waterTank4
           x: 380; y: 80
           tankName: "初处理池"
           maxLevel: 2.0
           liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
           currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/0.0;
       }
       WaterTank {
           id:waterTank5
           x: 670; y: 300
           tankName: "沉淀池"
           maxLevel: 2.0
           liquidColor: currentLevel > maxLevel * 0.8 ? "red" : "blue"
           currentLevel: /*Backend.height1 > maxLevel ? 2.0 : Backend.height1*/1.5;

       }
       Shape{
           id:complexPipe
           anchors.fill: parent
           anchors.rightMargin: 0
           anchors.bottomMargin: 0
           anchors.leftMargin: 0
           anchors.topMargin: 0
           ShapePath{
               strokeWidth: 12;
               strokeColor: "lightblue"
               startX: 130 /*+ waterTank1.width * 2*/;
               startY: 80
               fillColor: "transparent"
               PathLine{
                   x: 350;
                   y: 80
               }

           }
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
               startX: 240 ;
               startY: 80
               fillColor: "transparent"
               PathLine{
                   x: 240;
                   y: 200;
               }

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
               startX: 240 ;
               startY: 200;
               fillColor: "transparent"
               PathLine{
                   x: 350;
                   y: 200;
               }

           }
    }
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
               startX: 410 /*+ waterTank1.width * 2*/;
               startY: 80
               fillColor: "transparent"
               PathLine{
                   x: 590;
                   y: 80
               }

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
               startX: 590 /*+ waterTank1.width * 2*/;
               startY: 80
               fillColor: "transparent"
               PathLine{
                   x: 590;
                   y: 90
               }

           }
       }
       //中间过滤器
       MidLayer{
         id:midlayer1;
         width: 80;
         height: 150;
         x:550
         y:90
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
               startX: 590 /*+ waterTank1.width * 2*/;
               startY: 245
               fillColor: "transparent"
               PathLine{
                   x: 590;
                   y: 300
               }

           }
           ShapePath{
               strokeWidth: 12;
               strokeColor: "lightblue"
               startX: 590 /*+ waterTank1.width * 2*/;
               startY: 300
               PathLine{
                   x: 640;
                   y: 300
               }

           }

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
               startX: 700 /*+ waterTank1.width * 2*/;
               startY: 300
               fillColor: "transparent"
               PathLine{
                   x: 775;
                   y: 300
               }
               PathLine{
                   x: 775;
                   y: 240
               }

           }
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
               startX: 775 /*+ waterTank1.width * 2*/;
               startY: 85
               fillColor: "transparent"
               PathLine{
                   x: 775;
                   y: 80
               }
               PathLine{
                   x: 880;
                   y: 80
               }
               PathLine{
                   x: 880;
                   y: 180
               }
//               PathLine{
//                   x: 950;
//                   y: 180
//               }

           }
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
               startX: 880 /*+ waterTank1.width * 2*/;
               startY: 180
               fillColor: "transparent"
               PathLine{
                   x: 880;
                   y: 300
               }
               PathLine{
                   x: 950;
                   y: 300
               }
           }
       }
//       Rectangle{
//            width: 180
//            height: 80
//            x:950
//            y:150
//            color: "lightblue"
//            Text {
//                text: qsTr("生活垃圾渗滤液处理工艺流程")
//                anchors.centerIn: parent
//            }
//       }
       Rectangle{
            width: 180
            height: 80
            x:950
            y:270
            color: "lightblue"
            Text {
                text: qsTr("至生物-化学综合处理系统")
                anchors.centerIn: parent
            }
       }
       CarbonFilter{
            width: 93
            height: 154
            x:732
            y:90
       }
       PipeValve {
            id:valve1
            x:197
            y:65
            width: 20
            isHorizental: valveControl.isFlowing;
            isOpen: valveControl.isFlowing
            onValveClicked:{
                valveControl.trigerValve();
            }
        }//阀门
//       PipeValve {
//            id:valve5
//            x:920
//            y:167
//            width: 20
//            isHorizental: valveControl.isFlowing5;
//            isOpen: valveControl.isFlowing5
//            onValveClicked:{
//                valveControl.trigerValve5();
//            }
//        }//阀门
       PipeValve {
            id:valve6
            x:920
            y:287
            width: 20
            isHorizental: valveControl.isFlowing6;
            isOpen: valveControl.isFlowing6
            onValveClicked:{
                valveControl.trigerValve6();
            }
        }//阀门
        Pump{
            id:pump1
            x:506
            y:67
            height: 26
            width: 28
            isOpen: pumpControl.isRunning1;
            onPumpClicked: {
                pumpControl.trigerPump1();
            }

        }

        Pump {
            id: pump2
            x: 262
            y: 181
            width: 28
            height: 26
            isOpen: pumpControl.isRunning2
            onPumpClicked: {
                pumpControl.trigerPump2();
            }
        }

        Pump {
            id: pump3
            x: 262
            y: 67
            width: 28
            height: 26
            isOpen: pumpControl.isRunning3
            onPumpClicked: {
                pumpControl.trigerPump3();
            }
        }

        PipeValve {
            id: valve2
            x: 434
            y: 65
            width: 20
            isOpen: valveControl.isFlowing2
            isHorizental: valveControl.isFlowing2
            onValveClicked:{
                valveControl.trigerValve2();
            }
        }

        //泵
        PipeValve {
            id:valve3
            x:320
            y:181
            width: 20
            isHorizental: valveControl.isFlowing3;
            isOpen: valveControl.isFlowing3
            onValveClicked:{
                valveControl.trigerValve3();
            }
        }

        PipeValve {
            id: valve4
            x: 725
            y: 285
            width: 20
            isOpen: valveControl.isFlowing4
            isHorizental: valveControl.isFlowing4
            onValveClicked:{
                valveControl.trigerValve4();
            }
        }

        Pump {
            id: pump4
            x: 759
            y: 285
            width: 28
            height: 26
            isOpen: pumpControl.isRunning4
            onPumpClicked: {
                pumpControl.trigerPump4();
            }
        }//阀门
    }

    //管道
