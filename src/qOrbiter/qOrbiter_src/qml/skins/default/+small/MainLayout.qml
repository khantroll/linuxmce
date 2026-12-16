import QtQuick 2.2
import QtGraphicalEffects 1.0
import org.linuxmce.screens 1.0
import "."
import "components"
/*! This File is designed to be the main layout that can be switched in and out for various forms */
Item {
    id:layout
    anchors.fill: qmlRoot

    Connections{
        target: qmlRoot
        onScreenSaverActivated:{
            uiOn=false
            pageLoader.toggleContent(false)
        }
        onResetTimeout:{
            pageLoader.toggleContent(true)
        }
    }
    Rectangle{
        anchors.fill: parent
        color:"black"
    }
    property bool uiOn:true
    function raiseNavigation(raise){
        uiOn=raise;
    }

    QmlPictureFrame {
        id: qmlPictureFrame
        MouseArea{
            anchors.fill: parent
            onClicked: uiOn=!uiOn
        }
    }

    MediaInterface{
        id:mediaPlayer
        anchors.centerIn: parent
        height:parent.height
        width:parent.width
    }


    readonly property real u: Math.max(1, Math.min(width, height) / 390)
    property bool moreOpen: false
    // Same rule as the old footer: bars only on the home screen, never over the screensaver.
    readonly property bool onHome: manager.currentScreen === "Screen_1.qml" && !qmlRoot.screensaverActive
    onOnHomeChanged: moreOpen = false

    function go(screenName) {
        moreOpen = false
        manager.currentScreen = screenName
    }

    PageLoader {
        id: pageLoader
        anchors{
            top:header.bottom
            left:layout.left
            right:layout.right
            bottom:footer.top
        }
    }

    Component{
        id:roomSelector
        RoomSelector{
        }
    }

    Rectangle {
        id: header
        anchors { top: parent.top; left: parent.left; right: parent.right }
        visible: layout.onHome
        height: visible ? 64 * layout.u : 0
        color: appStyle.phone_bg

        PhoneButton {
            u: layout.u
            anchors { left: parent.left; leftMargin: 12 * layout.u; verticalCenter: parent.verticalCenter }
            width: Math.min(implicitWidth, parent.width - 24 * layout.u)
            text: roomList.currentRoom + "  \u25BE"
            onActivated: qmlRoot.createPopup(roomSelector)
        }
    }

    Rectangle {
        id: more
        visible: layout.moreOpen
        z: 10
        anchors { left: parent.left; right: parent.right; bottom: footer.top }
        height: menu.height + 24 * layout.u
        color: appStyle.phone_card
        border.color: appStyle.phone_border

        Column {
            id: menu
            x: 12 * layout.u
            y: 12 * layout.u
            width: parent.width - 24 * layout.u
            spacing: 8 * layout.u

            PhoneButton { u: layout.u; width: parent.width; text: appStyle.lightTheme ? qsTr("Use dark theme") : qsTr("Use light high-contrast theme"); onActivated: appStyle.lightTheme = !appStyle.lightTheme }
            PhoneButton { u: layout.u; width: parent.width; text: qsTr("Sleeping Menu"); onActivated: layout.go(Screens.Sleeping) }
            PhoneButton { u: layout.u; width: parent.width; text: qsTr("Advanced Menu"); onActivated: layout.go(Screens.AdvancedOptions) }
            PhoneButton { u: layout.u; width: parent.width; text: qsTr("Power"); onActivated: layout.go(Screens.Power) }
            PhoneButton { u: layout.u; width: parent.width; text: qsTr("ToggleUI"); onActivated: { layout.moreOpen = false; qmlRoot.screenSaverActivated() } }
        }
    }

    Rectangle {
        id: footer
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        visible: layout.onHome
        height: visible ? 64 * layout.u : 0
        color: appStyle.phone_card

        Row {
            id: nav
            anchors.fill: parent
            anchors.margins: 8 * layout.u
            spacing: 6 * layout.u
            readonly property real itemWidth: (width - 3 * spacing) / 4

            PhoneButton { u: layout.u; width: nav.itemWidth; text: qsTr("Home"); selected: !layout.moreOpen && pageLoader.source.toString().indexOf("Screen_1.qml") >= 0; onActivated: layout.go("Screen_1.qml") }
            PhoneButton { u: layout.u; width: nav.itemWidth; text: qsTr("Media"); onActivated: layout.go(Screens.Media) }
            PhoneButton { u: layout.u; width: nav.itemWidth; text: qsTr("Security"); onActivated: layout.go(Screens.Security) }
            PhoneButton { u: layout.u; width: nav.itemWidth; text: qsTr("More"); selected: layout.moreOpen; onActivated: layout.moreOpen = !layout.moreOpen }
        }
    }

}
