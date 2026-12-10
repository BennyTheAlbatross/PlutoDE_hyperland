import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    IpcHandler { target: "power"; function toggle(): void { UiState.togglePower() } }
    PanelWindow {
        id: power
        visible: UiState.powerOpen
        screen: Hyprland.focusedMonitor
            ? Quickshell.screens.find(candidate => candidate.name === Hyprland.focusedMonitor.name)
            : Quickshell.screens[0]
        anchors { top: true; right: true }
        margins { top: 32; right: 3 }
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true
        focusable: true
        implicitWidth: 440; implicitHeight: 125; color: Theme.face
        Rectangle {
            anchors.fill: parent; anchors.margins: 2; color: Theme.face; border.width: 2; border.color: Theme.shadow
            ColumnLayout {
                anchors { fill: parent; margins: 8 }
                Rectangle { Layout.fillWidth: true; implicitHeight: 28; color: Theme.selection; Text { anchors.centerIn: parent; text: "Power"; color: Theme.light; font.family: Theme.font; font.bold: true } }
                RowLayout {
                    Layout.fillWidth: true
                    PlutoButton { Layout.fillWidth: true; text: "Suspend"; onClicked: Quickshell.execDetached(["systemctl", "suspend"]) }
                    PlutoButton { Layout.fillWidth: true; text: "Reboot"; onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
                    PlutoButton { Layout.fillWidth: true; text: "Shutdown"; onClicked: Quickshell.execDetached(["systemctl", "poweroff"]) }
                    PlutoButton { Layout.fillWidth: true; text: "Logout"; onClicked: Quickshell.execDetached(["hyprctl", "dispatch", "exit"]) }
                    PlutoButton { text: "X"; onClicked: UiState.powerOpen = false }
                }
            }
        }
    }
}
