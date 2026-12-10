import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland

Scope {
    function applicationName(toplevel) {
        if (!toplevel)
            return ""

        const details = toplevel.lastIpcObject || {}
        const waylandId = toplevel.wayland ? toplevel.wayland.appId : ""
        const raw = String(waylandId || details.class || details.initialClass || "").replace(/\.desktop$/i, "")
        if (!raw)
            return ""

        const known = {
            "com.brave.browser": "Brave",
            "brave-browser": "Brave",
            "com.mitchellh.ghostty": "Ghostty",
            "nemo": "Files",
            "org.kde.dolphin": "Dolphin",
            "org.gnome.nautilus": "Files",
            "org.mozilla.firefox": "Firefox",
            "code-oss": "Code",
            "com.visualstudio.code": "Code"
        }
        const lower = raw.toLowerCase()
        if (known[lower])
            return known[lower]

        const leaf = raw.includes(".") ? raw.split(".").pop() : raw
        return leaf.replace(/[-_]+/g, " ").replace(/\b\w/g, letter => letter.toUpperCase())
    }

    function applicationIcon(name) {
        const app = name.toLowerCase()
        if (["alacritty", "ghostty", "kitty", "terminal"].includes(app))
            return Qt.resolvedUrl("icons/terminal.svg")
        if (["brave", "firefox", "chromium", "chrome"].includes(app))
            return Qt.resolvedUrl("icons/browser.svg")
        if (["files", "dolphin", "nemo", "thunar", "nautilus"].includes(app))
            return Qt.resolvedUrl("icons/files.svg")
        return Qt.resolvedUrl("icons/application.svg")
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 24
            exclusiveZone: 24
            WlrLayershell.layer: UiState.commandCenterOpen ? WlrLayer.Overlay : WlrLayer.Top
            Connections {
                target: UiState
                function onCommandCenterOpenChanged() {
                    bar.visible = false
                    Qt.callLater(() => { bar.visible = true })
                }
            }
            color: "transparent"

            Rectangle {
                id: leftSegment
                x: 3; y: 1; width: leftCluster.width + 12; height: 22
                color: Theme.face; border.width: 1; border.color: Theme.teal; z: -1
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: 1; color: Theme.shadow
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 }
                    height: 1; color: Theme.shadow
                }
            }
            Rectangle {
                x: centerCluster.x - 6; y: 1; width: centerCluster.width + 12; height: 22
                color: Theme.face; border.width: 1; border.color: Theme.teal; z: -1
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: 1; color: Theme.shadow
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 }
                    height: 1; color: Theme.shadow
                }
            }
            Rectangle {
                x: rightCluster.x - 6; y: 1; width: rightCluster.width + 12; height: 22
                color: Theme.face; border.width: 1; border.color: Theme.teal; z: -1
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: 1; color: Theme.shadow
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 }
                    height: 1; color: Theme.shadow
                }
            }

            Row {
                id: leftCluster
                anchors { left: parent.left; leftMargin: 3; verticalCenter: parent.verticalCenter }
                spacing: 3

                PlutoButton {
                    text: ""
                    implicitWidth: 30
                    iconSource: Qt.resolvedUrl("icons/start.svg")
                    Accessible.name: "Application launcher"
                    onClicked: Quickshell.execDetached(["qs", "ipc", "--newest", "call", "fullscreenLauncher", "toggle"])
                }

                Repeater {
                    model: Hyprland.workspaces.values.filter(workspace =>
                        workspace.id >= 1 && workspace.id <= 10
                        && workspace.monitor !== null
                        && workspace.monitor.name === bar.screen.name)
                    PlutoButton {
                        required property var modelData
                        text: modelData.id + ":" + modelData.name
                        buttonColor: modelData.focused ? Theme.selection : (modelData.urgent ? Theme.urgent : Theme.face)
                        textColor: modelData.urgent ? Theme.light : modelData.focused ? Theme.selectionText : Theme.ink
                        onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + modelData.id + " })")
                    }
                }

            }


            Row {
                id: centerCluster
                anchors.centerIn: parent
                spacing: 3

                Rectangle {
                    id: focusedWindow
                    readonly property var workspaceWindows: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.toplevels.values : []
                    readonly property var focusedApp: workspaceWindows.find(window => window.activated) || null
                    readonly property string appName: applicationName(focusedApp)
                    readonly property bool onThisScreen: focusedApp !== null
                        && appName.length > 0
                        && Hyprland.focusedMonitor !== null
                        && Hyprland.focusedMonitor.name === bar.screen.name
                    visible: onThisScreen
                    anchors.verticalCenter: parent.verticalCenter
                    width: visible ? titleContents.implicitWidth + 6 : 0
                    height: 20
                    color: Theme.selection
                    border.width: 1
                    border.color: Theme.shadow

                    Row {
                        id: titleContents
                        anchors { left: parent.left; leftMargin: 3; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Image {
                            width: 15; height: 15
                            anchors.verticalCenter: parent.verticalCenter
                            source: applicationIcon(focusedWindow.appName)
                            sourceSize: Qt.size(15, 15)
                        }
                        Text {
                            width: Math.min(145, implicitWidth)
                            anchors.verticalCenter: parent.verticalCenter
                            text: focusedWindow.appName
                            color: Theme.light
                            font.family: Theme.font
                            font.bold: true
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                        PlutoButton {
                            width: 18; height: 18; padding: 0; iconSize: 18
                            text: ""
                            iconSource: Qt.resolvedUrl("icons/float-window.svg")
                            Accessible.name: "Toggle floating"
                            onClicked: Hyprland.dispatch("hl.dsp.window.float({ action = 'toggle' })")
                        }
                        PlutoButton {
                            width: 18; height: 18; padding: 0; iconSize: 18
                            text: ""
                            iconSource: Qt.resolvedUrl("icons/close-window.svg")
                            Accessible.name: "Close window"
                            onClicked: Hyprland.dispatch("hl.dsp.window.close()")
                        }
                    }
                }

                PlutoButton {
                    id: clockButton
                    visible: !UiState.commandCenterOpen
                    text: Qt.formatDateTime(clock.date, "ddd dd MMM  HH:mm")
                    buttonColor: Theme.selection
                    textColor: Theme.light
                    onClicked: UiState.toggleCalendar()
                }
            }
            SystemClock { id: clock; precision: SystemClock.Seconds }

            Row {
                id: rightCluster
                anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
                spacing: 3

                PlutoButton {
                    text: ""; iconSource: Qt.resolvedUrl("icons/clipboard.svg"); Accessible.name: "Clipboard"
                    buttonColor: UiState.clipboardOpen ? Theme.selection : Theme.utility
                    onClicked: UiState.toggleClipboard()
                }
                PlutoButton {
                    text: ""; iconSource: Qt.resolvedUrl("icons/codex.svg"); iconSize: 18
                    Accessible.name: "Codex and ChatGPT"
                    buttonColor: UiState.codexOpen ? Theme.selection : Theme.utility
                    onClicked: UiState.toggleCodex()
                }
                PlutoButton {
                    text: ""; iconSource: Qt.resolvedUrl("icons/joplin.svg"); Accessible.name: "Joplin notes (Alt+P)"
                    buttonColor: UiState.joplinOpen ? Theme.selection : Theme.utility
                    onClicked: UiState.toggleJoplin()
                }
                PlutoButton {
                    text: ""; iconSource: Qt.resolvedUrl("icons/tailscale.svg"); Accessible.name: "Tailscale devices"
                    buttonColor: Theme.utility; onClicked: UiState.toggleTailscale()
                }
                PlutoButton {
                    text: ""; iconSource: Qt.resolvedUrl("icons/audio.svg"); Accessible.name: "Volume"
                    buttonColor: Theme.utility
                    onClicked: UiState.toggleVolume()
                    WheelHandler { onWheel: event => Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", event.angleDelta.y > 0 ? "5%+" : "5%-"]) }
                }
                PlutoButton {
                    visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
                    iconSource: Qt.resolvedUrl("icons/battery.svg")
                    text: UPower.displayDevice ? Math.round(UPower.displayDevice.percentage * 100) + "%" : ""
                    buttonColor: Theme.utility
                }
                PlutoButton {
                    text: ""; implicitWidth: 32
                    iconSource: Qt.resolvedUrl("icons/command-planet.svg")
                    iconSize: 20
                    Accessible.name: "Command center"
                    buttonColor: UiState.commandCenterOpen ? Theme.selection : Theme.utility
                    onClicked: UiState.toggleCommandCenter()
                }
            }

            Process {
                id: media
                property string text: ""
                command: ["sh", "-c", "playerctl metadata --format '{{ artist }} — {{ title }}' 2>/dev/null || true"]
                stdout: StdioCollector { onStreamFinished: media.text = text.trim().slice(0, 36) }
                running: true
            }
            Timer { interval: 2000; running: true; repeat: true; onTriggered: media.running = true }
        }
    }
}
