import QtQuick 2.2
import "../../components"
import org.linuxmce.screens 1.0

/*! Phone home: what is playing, then this room's scenarios as large buttons. */
StyledScreen {
    id: screen
    onScreenOpen: manager.setBoundStatus(false)
    readonly property real u: Math.max(1, Math.min(width, height) / 390)

    function openFloorplan(type) {
        switch (type) {
        case 2: manager.currentScreen = Number(Screens.Lights); break
        case 5: manager.currentScreen = Screens.Media; break
        case 1: manager.currentScreen = Screens.Climate; break
        case 3: manager.currentScreen = Screens.Telephony; break
        case 4: manager.currentScreen = Screens.Security; break
        }
    }

    Rectangle {
        anchors.fill: parent
        color: appStyle.phone_bg
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 12 * screen.u
        contentHeight: column.height
        clip: true

        Column {
            id: column
            width: parent.width
            spacing: 10 * screen.u

            Rectangle {
                visible: dcenowplaying.b_mediaPlaying
                width: parent.width
                height: 72 * screen.u
                radius: 14 * screen.u
                color: appStyle.phone_card
                border.color: appStyle.phone_accent

                Column {
                    anchors.fill: parent
                    anchors.margins: 12 * screen.u
                    spacing: 4 * screen.u
                    Text {
                        text: qsTr("Now playing")
                        color: appStyle.phone_text2
                        font.pixelSize: 13 * screen.u
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: dcenowplaying.mediatitle === "" ? dcenowplaying.qs_mainTitle : dcenowplaying.mediatitle
                        color: appStyle.phone_text
                        font.pixelSize: 19 * screen.u
                        font.bold: true
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: manager.setCurrentScreen(dcenowplaying.qs_screen)
                }
            }

            Repeater {
                model: qmlRoot.scenarios
                delegate: Rectangle {
                    id: section
                    width: column.width
                    height: body.height + 24 * screen.u
                    radius: 14 * screen.u
                    color: appStyle.phone_card
                    property int type: floorplantype

                    Column {
                        id: body
                        x: 12 * screen.u
                        y: 12 * screen.u
                        width: parent.width - 24 * screen.u
                        spacing: 8 * screen.u

                        Item {
                            width: parent.width
                            height: 48 * screen.u
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: name
                                color: appStyle.phone_text
                                font.pixelSize: 19 * screen.u
                                font.bold: true
                            }
                            PhoneButton {
                                u: screen.u
                                anchors.right: parent.right
                                text: qsTr("Open")
                                onActivated: screen.openFloorplan(section.type)
                            }
                        }

                        Flow {
                            width: parent.width
                            spacing: 8 * screen.u
                            Repeater {
                                id: scenarioButtons
                                model: switch (section.type) {
                                       case 2: return currentRoomLights
                                       case 5: return currentRoomMedia
                                       case 1: return currentRoomClimate
                                       case 3: return currentRoomTelecom
                                       case 4: return currentRoomSecurity
                                       }
                                delegate: PhoneButton {
                                    u: screen.u
                                    width: Math.min(implicitWidth, body.width)
                                    text: title
                                    onActivated: manager.execGrp(params)
                                }
                            }
                        }

                        Text {
                            visible: scenarioButtons.count === 0
                            text: qsTr("No scenarios in this room")
                            color: appStyle.phone_text2
                            font.pixelSize: 14 * screen.u
                        }
                    }
                }
            }
        }
    }
}
