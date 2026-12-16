import QtQuick 2.2

Rectangle {
    id: button
    property alias text: label.text
    property bool selected: false
    property real u: 1
    signal activated()

    implicitWidth: label.implicitWidth + 28 * u
    implicitHeight: 48 * u
    radius: 10 * u
    color: area.pressed ? appStyle.phone_card : appStyle.phone_button
    border.width: activeFocus || selected ? 3 * u : 1
    border.color: activeFocus || selected ? appStyle.phone_accent : appStyle.phone_border
    activeFocusOnTab: true
    Keys.onReturnPressed: activated()
    Keys.onEnterPressed: activated()

    Text {
        id: label
        anchors.centerIn: parent
        width: Math.min(implicitWidth, button.width - 8 * button.u)
        elide: Text.ElideRight
        color: button.selected ? appStyle.phone_accent : appStyle.phone_text
        font.pixelSize: 16 * button.u
    }
    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: button.activated()
    }
}
