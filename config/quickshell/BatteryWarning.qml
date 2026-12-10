import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower

Scope {
    id: root
    readonly property var battery: UPower.displayDevice
    readonly property bool low: UPower.onBattery && battery && battery.isLaptopBattery && battery.percentage <= 0.05
    property bool dismissed: false
    onLowChanged: { dismissed = false; if (low) notification.running = true }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.low && !root.dismissed
            anchors { top: true; left: true; right: true }
            margins { top: 55; left: 40; right: 40 }
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            implicitHeight: 160
            color: Theme.face
            Rectangle {
                anchors.fill: parent
                color: Theme.face
                border.width: 4; border.color: Theme.urgent
                Rectangle {
                    anchors.fill: parent; anchors.margins: 4
                    color: Theme.urgent
                    opacity: 0.06
                    SequentialAnimation on opacity {
                        running: root.low && !root.dismissed; loops: Animation.Infinite
                        NumberAnimation { to: 0.25; duration: 900 }
                        NumberAnimation { to: 0.06; duration: 900 }
                    }
                }
                ColumnLayout {
                    anchors { fill: parent; margins: 18 }
                    Text { Layout.fillWidth: true; text: "LOW BATTERY — " + Math.round(root.battery ? root.battery.percentage * 100 : 0) + "%"; color: Theme.urgent; font.family: Theme.font; font.pixelSize: 26; font.bold: true }
                    Text { Layout.fillWidth: true; text: "Connect power now. Automatic shutdown at 2%. Save your work."; wrapMode: Text.Wrap; color: Theme.ink; font.family: Theme.font; font.pixelSize: 16 }
                    PlutoButton { text: "Dismiss warning"; onClicked: root.dismissed = true }
                }
            }
        }
    }
    Process { id: notification; command: ["notify-send", "--urgency=critical", "Low battery: 5% or less", "Connect power and save your work. Automatic shutdown at 2%."] }
}
