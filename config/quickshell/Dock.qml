import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: dock
            required property var modelData
            screen: modelData
            anchors { left: true; bottom: true }
            margins { left: Math.max(0, Math.round((dock.screen.width - dock.implicitWidth) / 2)); bottom: 10 }
            exclusionMode: ExclusionMode.Ignore
            aboveWindows: true
            implicitWidth: 166
            implicitHeight: 54
            color: "transparent"
            readonly property var workspaceWindows: Hyprland.focusedWorkspace
                ? Hyprland.focusedWorkspace.toplevels.values : []
            visible: UiState.commandCenterOpen && workspaceWindows.length === 0

            Rectangle {
                anchors.fill: parent
                color: Theme.face
                border.width: 2
                border.color: Theme.dark

                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: 2
                    color: Theme.light
                }
                Rectangle {
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 2 }
                    width: 2
                    color: Theme.light
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 }
                    height: 2
                    color: Theme.shadow
                }
                Rectangle {
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 2 }
                    width: 2
                    color: Theme.shadow
                }

                RowLayout {
                    anchors { fill: parent; margins: 6 }
                    spacing: 5

                    DockButton {
                        iconSource: "file://" + Quickshell.env("HOME") + "/.local/share/icons/Chicago95/apps/48/utilities-terminal.png"
                        label: "Terminal"
                        onClicked: Quickshell.execDetached(["alacritty"])
                    }
                    DockButton {
                        iconSource: "file://" + Quickshell.env("HOME") + "/.local/share/icons/Chicago95/apps/48/web-browser.png"
                        label: "Browser"
                        onClicked: Quickshell.execDetached(["gtk-launch", "com.brave.Browser"])
                    }
                    DockButton {
                        iconSource: "file://" + Quickshell.env("HOME") + "/.local/share/icons/Chicago95/apps/48/system-file-manager.png"
                        label: "This Computer"
                        onClicked: Quickshell.execDetached(["nautilus", "--new-window"])
                    }
                }
            }
        }
    }
}
