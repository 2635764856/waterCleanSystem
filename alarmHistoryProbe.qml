import QtQuick 2.12
import QtQuick.Window 2.12

Window {
    id: root
    visible: false
    width: 320
    height: 240

    Component.onCompleted: {
        var component = Qt.createComponent("file:///D:/myQtCode/waterCleanSystem/PlayGround/alarmHistory.qml")
        console.log("component status:", component.status)
        console.log("component errors:", component.errorString())

        if (component.status === Component.Ready) {
            var item = component.createObject(root)
            console.log("created item:", item !== null)
            if (item) {
                console.log("item size:", item.width, item.height)
            }
        }

        Qt.quit()
    }
}
