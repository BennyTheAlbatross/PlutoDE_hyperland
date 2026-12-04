import QtQuick 2.15
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920; height: 1080; color: "#000000"
    property int sessionIndex: session.index

    TextConstants { id: textConstants }
    Starfield { anchors.fill: parent }

    Connections {
        target: sddm
        function onLoginFailed() { password.text = ""; message.text = textConstants.loginFailed }
        function onLoginSucceeded() { message.text = textConstants.loginSucceeded }
        function onInformationMessage(value) { message.text = value }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 460; height: 330
        color: "#dca8a8a8"; border.width: 3; border.color: "#008080"
        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top }; height: 46; color: "#008080" }

        Text {
            anchors { top: parent.top; left: parent.left; topMargin: 13; leftMargin: 16 }
            text: "PLUTODE  //  AUTHORIZATION"; color: "white"; font.family: "JetBrains Mono"; font.bold: true; font.pixelSize: 15
        }

        Column {
            anchors.centerIn: parent; width: 330; spacing: 9
            Text { text: "PILOT ID"; color: "#004f4f"; font.family: "JetBrains Mono"; font.bold: true }
            TextBox { id: username; width: parent.width; height: 34; text: userModel.lastUser; font.pixelSize: 14; KeyNavigation.tab: password }
            Text { text: "ACCESS CODE"; color: "#004f4f"; font.family: "JetBrains Mono"; font.bold: true }
            PasswordBox {
                id: password; width: parent.width; height: 34; font.pixelSize: 14; KeyNavigation.backtab: username; KeyNavigation.tab: session
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { sddm.login(username.text, password.text, sessionIndex); event.accepted = true }
                }
            }
            Row {
                spacing: 8
                Text { anchors.verticalCenter: parent.verticalCenter; text: "FLIGHT PLAN"; color: "#004f4f"; font.family: "JetBrains Mono"; font.bold: true }
                ComboBox { id: session; width: 220; height: 32; model: sessionModel; index: sessionModel.lastIndex; font.pixelSize: 12; KeyNavigation.backtab: password; KeyNavigation.tab: loginButton }
            }
            Rectangle {
                id: loginButton; width: parent.width; height: 38; color: loginMouse.pressed ? "#005f5f" : "#008080"; border.width: 2; border.color: "#000000"
                Text { anchors.centerIn: parent; text: "ENGAGE SESSION"; color: "white"; font.family: "JetBrains Mono"; font.bold: true }
                MouseArea { id: loginMouse; anchors.fill: parent; onClicked: sddm.login(username.text, password.text, sessionIndex) }
            }
            Text { id: message; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: "#800000"; font.family: "JetBrains Mono"; font.pixelSize: 11 }
        }
    }

    Text {
        id: clock; anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 34 }
        color: "#b8ffff"; font.family: "JetBrains Mono"; font.pixelSize: 18; font.bold: true
    }
    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: clock.text = Qt.formatDateTime(new Date(), "dddd dd MMMM  //  HH:mm:ss").toUpperCase() }

    Row {
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 28 }; spacing: 12
        Repeater {
            model: ["SUSPEND", "RESTART", "SHUT DOWN"]
            Rectangle {
                width: 120; height: 34; color: "#b0008080"; border.width: 1; border.color: "#8fffff"
                Text { anchors.centerIn: parent; text: modelData; color: "white"; font.family: "JetBrains Mono"; font.pixelSize: 11 }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { if (index === 0) sddm.suspend(); else if (index === 1) sddm.reboot(); else sddm.powerOff() }
                }
            }
        }
    }

    Component.onCompleted: { if (username.text === "") username.focus = true; else password.focus = true }
}
