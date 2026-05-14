import QtQuick 2.0
import QtQuick.Controls 2.12
import QtQml 2.12
import "qrc:/SelfDesignedParts"
import "../MonitorDataTable"
Rectangle {
//    anchors.fill: parent
    width: 1600
    height: 937
    StackView{
        id:mainStack
        anchors.fill: parent
        initialItem: "qrc:/PlayGround/dataChart.qml"
    }
    // 统一监听按钮信号并替换 StackView 当前页面。
    Connections{
        target: buttonSignal;
        onDataChartLine:{
            mainStack.replace("qrc:/PlayGround/dataChart.qml"/*,mainStack.Immediate*/);
        }
        onWaterStepAll:{
            mainStack.replace("qrc:/PlayGround/cleanStepOverall.qml");
        }
        onTrashCleanStep:{
            mainStack.replace("qrc:/PlayGround/trashWaterCleanStep.qml"/*,mainStack.Immediate*/);
        }
        onFactoryCleanStep:{
            mainStack.replace("qrc:/PlayGround/facCleanStep.qml")
        }
        onFirstCleanStep:{
            mainStack.replace("qrc:/PlayGround/waterCleanStep.qml"/*,mainStack.Immediate*/)
        }
        onHistoryData:{
            mainStack.replace("qrc:/PlayGround/historyData.qml");
        }
        onAlarmHistory:{
            mainStack.replace("qrc:/PlayGround/alarmHistory.qml");
        }
        onLogDisplay:{
            mainStack.replace("qrc:/PlayGround/logDisplay.qml");
        }
    }
}
