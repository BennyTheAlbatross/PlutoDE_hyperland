import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

Scope {
    id: root
    property bool open: false

    IpcHandler {
        target: "help"
        function toggle(): void { root.open = !root.open }
        function close(): void { root.open = false }
    }

    PanelWindow {
        id: overlay
        visible: root.open
        screen: Hyprland.focusedMonitor
            ? Quickshell.screens.find(candidate => candidate.name === Hyprland.focusedMonitor.name)
            : Quickshell.screens[0]
        anchors { top: true; right: true; bottom: true; left: true }
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true
        focusable: false
        WlrLayershell.layer: WlrLayer.Overlay
        color: "transparent"
        mask: Region {
            width: root.open ? overlay.width : 0
            height: root.open ? overlay.height : 0
        }

        Item {
            anchors.fill: parent
            MouseArea {
                anchors.fill: parent
                onClicked: root.open = false
            }

            Rectangle {
                id: card
                z: 1
                anchors.centerIn: parent
                width: Math.min(parent.width - 32, 760)
                height: Math.min(parent.height - 32, 700)
                color: Theme.face
                border.width: 3
                border.color: Theme.shadow

                ColumnLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        color: Theme.selection
                        Text {
                            anchors.centerIn: parent
                            text: "PlutoDE · HOTKEY GUIDE"
                            color: Theme.light
                            font.family: Theme.font
                            font.bold: true
                            font.pixelSize: 17
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Window controls · launcher · workspaces · system"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        horizontalAlignment: Text.AlignHCenter
                    }

                    ScrollView {
                        id: guide
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded
                        Text {
                            width: guide.availableWidth
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 14
                            lineHeight: 1.2
                            text: "WINDOWS\n" +
                                "Alt + Enter                 Open terminal\n" +
                                "Alt + Shift + Enter         Open floating terminal\n" +
                                "Alt + Q                     Close focused window\n" +
                                "Alt + F                     Toggle fullscreen\n" +
                                "Alt + Shift + Space         Toggle floating / tiled\n" +
                                "Alt + left-drag              Move a window with the mouse\n" +
                                "Alt + right-drag             Resize a window with the mouse\n" +
                                "Alt + Shift + arrows        Move tiled window / nudge floating window\n" +
                                "Alt + Shift + J / K / L / ; Move window in tiled layout\n" +
                                "Alt + arrows / J K L ;      Focus window by direction\n" +
                                "Alt + R, then arrows        Resize window in 10 px steps\n" +
                                "Alt + R, then J K L ;       Resize with letter keys\n" +
                                "Enter or Esc                Leave resize mode\n" +
                                "Alt + H / V                 Preselect horizontal / vertical split\n" +
                                "Alt + E                     Toggle split direction\n" +
                                "Alt + S                     Toggle tabbed group\n" +
                                "Alt + W / A                 Next / previous tab in group\n" +
                                "Alt + Ctrl + Space          Cycle floating windows\n\n" +
                                "WORKSPACES\n" +
                                "Alt + 1–0                   Switch to workspace 1–10\n" +
                                "Alt + Shift + 1–0           Send window to workspace 1–10\n" +
                                "Three-finger horizontal     Switch workspace\n\n" +
                                "LAUNCHERS & MENUS\n" +
                                "Alt + Space                 Application launcher\n" +
                                "Super + Space               Native Pluto app launcher\n" +
                                "Alt + Shift + F             Open PlutoYazi file manager\n" +
                                "Alt + Shift + V             Clipboard applet (j/k, Enter copy)\n" +
                                "Alt + Shift + H             Toggle this help (click outside to close)\n" +
                                "Alt + Shift + E             Power menu\n" +
                                "Super (tap)                 Toggle cockpit / command center\n" +
                                "Super + Ctrl + Space        Power menu\n" +
                                "Super + Ctrl + X            Codex menu\n" +
                                "Alt + P                     Joplin notes (j/k, h/l, / search)\n\n" +
                                "OVERLAYS & DISPLAY\n" +
                                "Super + Shift + Enter       Toggle terminal overlay\n" +
                                "Super + F                   Toggle transparent always-on-top window\n" +
                                "Super + Shift + F           Open PlutoYazi overlay\n" +
                                "Super + Shift + B           Toggle 50% window opacity\n" +
                                "Alt + Shift + B             Toggle 50% fullscreen-video opacity\n" +
                                "Alt + Shift + C             Reload Hyprland\n" +
                                "Alt + Shift + R             Restart Quickshell\n" +
                                "Print                       Screenshot selection\n\n" +
                                "AUDIO & BRIGHTNESS\n" +
                                "Volume keys                 Volume up / down / mute\n" +
                                "Microphone mute key         Toggle microphone mute\n" +
                                "Brightness keys             Brightness up / down"
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: "Alt + Shift + H toggles this guide · click outside to dismiss"
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                        }
                        PlutoButton { text: "Close"; onClicked: root.open = false }
                    }
                }
            }
        }
    }
}
