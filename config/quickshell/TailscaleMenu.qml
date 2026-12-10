import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: root
    property var peers: []
    property string backendState: "Unknown"
    property string selectedDevice: ""
    readonly property string actionScript: Quickshell.shellDir + "/../hypr/scripts/tailscale-action.sh"

    FileDialog {
        id: filePicker
        title: "Send files via Taildrop"
        fileMode: FileDialog.OpenFiles
        onAccepted: {
            const args = [root.actionScript, "send", root.selectedDevice]
            for (const url of selectedFiles)
                args.push(String(url).replace(/^file:\/\//, ""))
            Quickshell.execDetached(args)
        }
    }

    PanelWindow {
        id: popup
        visible: UiState.tailscaleOpen
        screen: Hyprland.focusedMonitor
            ? Quickshell.screens.find(candidate => candidate.name === Hyprland.focusedMonitor.name)
            : Quickshell.screens[0]
        anchors { top: true; right: true }
        margins { top: 32; right: 106 }
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true
        focusable: true
        implicitWidth: 430
        implicitHeight: Math.min(540, Math.max(150, 100 + peerColumn.implicitHeight))
        color: Theme.face

        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            color: Theme.face
            border.width: 2
            border.color: Theme.shadow

            ColumnLayout {
                anchors { fill: parent; margins: 8 }
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Tailscale — " + root.backendState
                        font.family: Theme.font; font.bold: true; font.pixelSize: 13
                        color: Theme.ink
                    }
                    PlutoButton {
                        text: root.backendState === "Running" ? "Disconnect" : "Connect"
                        onClicked: {
                            Quickshell.execDetached([root.actionScript, root.backendState === "Running" ? "down" : "up"])
                            refresh.restart()
                        }
                    }
                    PlutoButton { text: "X"; onClicked: UiState.tailscaleOpen = false }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.shadow }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: peerColumn.implicitHeight
                    clip: true

                    Column {
                        id: peerColumn
                        width: parent.width
                        spacing: 4

                        Text {
                            visible: root.peers.length === 0
                            text: root.backendState === "Running" ? "No devices found" : "Tailscale is disconnected"
                            font.family: Theme.font; color: Theme.ink
                        }

                        Repeater {
                            model: root.peers
                            Rectangle {
                                required property var modelData
                                width: peerColumn.width
                                height: 52
                                color: modelData.online ? Theme.utility : Theme.face
                                border.width: 1
                                border.color: Theme.shadow

                                RowLayout {
                                    anchors { fill: parent; margins: 5 }
                                    spacing: 7
                                    Rectangle {
                                        width: 9; height: 9; radius: 5
                                        color: modelData.online ? Theme.teal : Theme.shadow
                                        border.width: 1; border.color: Theme.shadow
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 0
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.name + (modelData.online ? "" : " (offline)")
                                            elide: Text.ElideRight
                                            font.family: Theme.font; font.bold: true; color: Theme.ink
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.ip
                                            elide: Text.ElideRight
                                            font.family: Theme.font; font.pixelSize: 11; color: Theme.ink
                                        }
                                    }
                                    PlutoButton {
                                        text: "Copy IP"
                                        enabled: modelData.ip.length > 0
                                        onClicked: Quickshell.execDetached([root.actionScript, "copy", modelData.ip])
                                    }
                                    PlutoButton {
                                        text: "Send…"
                                        enabled: modelData.online
                                        onClicked: {
                                            root.selectedDevice = modelData.dnsName || modelData.name
                                            filePicker.open()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Process {
        id: status
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    root.backendState = data.BackendState || "Unknown"
                    const result = []
                    const peerMap = data.Peer || {}
                    for (const key of Object.keys(peerMap)) {
                        const peer = peerMap[key]
                        const addresses = peer.TailscaleIPs || []
                        result.push({
                            name: peer.HostName || (peer.DNSName || key).replace(/\.$/, ""),
                            dnsName: (peer.DNSName || "").replace(/\.$/, ""),
                            ip: addresses.find(address => address.includes(".")) || addresses[0] || "",
                            online: peer.Online === true
                        })
                    }
                    result.sort((a, b) => Number(b.online) - Number(a.online) || a.name.localeCompare(b.name))
                    root.peers = result
                } catch (error) {
                    root.backendState = "Unavailable"
                    root.peers = []
                }
            }
        }
    }

    Timer {
        id: refresh
        interval: 3000
        repeat: UiState.tailscaleOpen
        running: UiState.tailscaleOpen
        onTriggered: status.running = true
        onRunningChanged: if (running) status.running = true
    }
}
