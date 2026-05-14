import QtQuick 2.0
import QtQuick.Shapes 1.12
Item {
    id:pipeValve
    property bool isOpen : false;
    property bool isHorizental: isOpen;
    readonly property color valveStrokeColor: isOpen ? "#1B5E20" : "#B71C1C"
    readonly property color valveFillColor: isOpen ? "#4CAF50" : "#E53935"
    width: 60;
    height: 30;
    signal valveClicked();
    Shape{
        id:rec;
        width: parent.width;
        height: parent.height;
        anchors.centerIn: parent;
        rotation: isHorizental ? 90 : 0
        transformOrigin: Item.Center
        Behavior on rotation {
            NumberAnimation {
                duration: 180
                easing.type: Easing.InOutQuad
            }
        }
        ShapePath{
            strokeColor: pipeValve.valveStrokeColor;
            strokeWidth: 2
            fillColor: pipeValve.valveFillColor;
            startX: 0;
            startY: 0;

            PathLine{
                x:rec.width;
                y:0;
            }
            PathLine{
                x:0;
                y:rec.height
            }
            PathLine{
                x:rec.width;
                y:rec.height;
            }
            PathLine{
                x:0;
                y:0;
            }
        }
    }
    MouseArea{
        anchors.fill: parent;
        cursorShape: Qt.PointingHandCursor;
        onClicked: {
            pipeValve.valveClicked();
        }
    }
}
