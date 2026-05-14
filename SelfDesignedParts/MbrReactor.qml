import QtQuick 2.12

Item {
    id: root

    implicitWidth: 140
    implicitHeight: 260

    property string deviceName: "MBR 膜组件"
    property int deviceState: 0
    property bool interactive: true
    property bool autoToggleState: true
    signal deviceClicked()

    readonly property color statusColor: deviceState === 0 ? "#546E7A"
                                        : deviceState === 1 ? "#00ACC1"
                                                            : "#E53935"
    readonly property color liquidColor: deviceState === 0 ? "#90A4AE" : "#1565C0"
    readonly property color membraneColor: deviceState === 0 ? "#CFD8DC" : "#E3F2FD"
    readonly property color pipeColor: deviceState === 0 ? "#78909C" : "#26A69A"
    readonly property string statusText: deviceState === 1 ? "RUN"
                                         : deviceState === 2 ? "FAULT"
                                                             : "STOP"

    Rectangle {
        id: tankShell
        width: parent.width
        height: parent.height * 0.85
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: "transparent"
        border.color: root.statusColor
        border.width: Math.max(2, root.width * 0.03)
        radius: width * 0.08
        clip: true

        Rectangle {
            id: mixedLiquor
            width: parent.width
            height: parent.height * 0.85
            anchors.bottom: parent.bottom
            opacity: root.deviceState === 0 ? 0.18 : 0.42
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.lighter(root.liquidColor, 1.15) }
                GradientStop { position: 1.0; color: root.liquidColor }
            }

            Rectangle {
                width: parent.width
                height: Math.max(1, root.width * 0.015)
                anchors.top: parent.top
                color: Qt.lighter(root.statusColor, 1.2)
            }
        }

        Rectangle {
            width: root.width * 0.12
            height: tankShell.height - mixedLiquor.height + root.height * 0.05
            anchors.bottom: membraneFrame.top
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.pipeColor
        }

        Item {
            id: membraneFrame
            width: parent.width * 0.65
            height: mixedLiquor.height * 0.8
            anchors.bottom: parent.bottom
            anchors.bottomMargin: mixedLiquor.height * 0.1
            anchors.horizontalCenter: parent.horizontalCenter

            Rectangle {
                width: parent.width
                height: root.height * 0.04
                anchors.top: parent.top
                color: root.pipeColor
                radius: 2
            }

            Rectangle {
                width: parent.width
                height: root.height * 0.04
                anchors.bottom: parent.bottom
                color: root.pipeColor
                radius: 2
            }

            Row {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: root.height * 0.04
                anchors.bottomMargin: root.height * 0.04
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: parent.width * 0.15

                Repeater {
                    model: 5

                    Rectangle {
                        width: Math.max(2, root.width * 0.03)
                        height: parent.height
                        color: root.deviceState === 0 ? root.membraneColor : root.statusColor
                        opacity: 0.85
                        radius: width / 2
                    }
                }
            }

            Item {
                anchors.fill: parent
                anchors.topMargin: root.height * 0.04

                Repeater {
                    model: 8

                    Rectangle {
                        width: root.width * (0.03 + (index % 3) * 0.015)
                        height: width
                        radius: width / 2
                        color: "white"
                        opacity: root.deviceState === 1 ? 0.6 : 0.0
                        x: parent.width * (0.1 + (index % 6) * 0.15)

                        NumberAnimation on y {
                            from: membraneFrame.height - root.height * 0.05
                            to: -root.height * 0.1
                            duration: 1500 + index * 300
                            loops: Animation.Infinite
                        }
                    }
                }
            }
        }

        Rectangle {
            width: parent.width * 0.55
            height: root.height * 0.08
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.height * 0.04
            anchors.horizontalCenter: parent.horizontalCenter
            radius: height * 0.25
            color: "#1C252B"
            border.color: root.statusColor
            border.width: Math.max(1, root.width * 0.015)

            Text {
                anchors.centerIn: parent
                text: root.statusText
                color: root.statusColor
                font.pixelSize: parent.height * 0.55
                font.bold: true
            }
        }
    }

    Text {
        anchors.top: tankShell.bottom
        anchors.topMargin: root.height * 0.04
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.deviceName
        color: "black"
        font.pixelSize: root.height * 0.06
        font.bold: true
        font.letterSpacing: 1.5
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        onClicked: {
            root.deviceClicked()
            if (root.autoToggleState && root.deviceState !== 2) {
                root.deviceState = (root.deviceState === 0) ? 1 : 0
            }
        }

        onPressed: root.scale = 0.96
        onReleased: root.scale = 1.0
    }

    Behavior on scale { NumberAnimation { duration: 100 } }
}
