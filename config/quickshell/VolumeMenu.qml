import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    PanelWindow {
        id: popup
        visible: UiState.volumeOpen
        screen: Hyprland.focusedMonitor
            ? Quickshell.screens.find(candidate => candidate.name === Hyprland.focusedMonitor.name)
            : Quickshell.screens[0]
        anchors { top: true; right: true }
        margins { top: 32; right: 184 }
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true
        focusable: true
        implicitWidth: 92
        implicitHeight: 270
        color: Theme.face

        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            color: Theme.face
            border.width: 2
            border.color: Theme.shadow

            ColumnLayout {
                anchors { fill: parent; margins: 7 }
                spacing: 7
                PlutoButton {
                    Layout.alignment: Qt.AlignHCenter
                    text: ""
                    iconSource: Qt.resolvedUrl("icons/audio.svg")
                    Accessible.name: volume.muted ? "Unmute" : "Mute"
                    onClicked: {
                        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                        refresh.restart()
                    }
                }
                Slider {
                    id: slider
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillHeight: true
                    orientation: Qt.Vertical
                    from: 0; to: 1.5; value: volume.level
                    stepSize: 0.01
                    onMoved: Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", value.toFixed(2)])
                    background: Rectangle {
                        x: slider.leftPadding + slider.availableWidth / 2 - 4
                        y: slider.topPadding
                        width: 8; height: slider.availableHeight
                        color: Theme.background; border.width: 1; border.color: Theme.shadow
                        Rectangle {
                            x: 2
                            width: 4
                            height: Math.max(0, (parent.height - 4) * slider.visualPosition)
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 2
                            color: Theme.teal
                        }
                    }
                    handle: Rectangle {
                            x: slider.leftPadding + slider.availableWidth / 2 - width / 2
                            y: slider.topPadding + slider.visualPosition * (slider.availableHeight - height)
                            width: 24; height: 14; color: Theme.face; border.width: 1; border.color: Theme.shadow
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
                                height: 1; color: Theme.light
                            }
                            Rectangle {
                                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 1 }
                                width: 1; color: Theme.light
                            }
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                                height: 1; color: Theme.shadow
                            }
                            Rectangle {
                                anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 1 }
                                width: 1; color: Theme.shadow
                            }
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Math.round(slider.value * 100) + "%"
                    font.family: Theme.font; color: Theme.ink
                }
                PlutoButton { Layout.alignment: Qt.AlignHCenter; text: "X"; onClicked: UiState.volumeOpen = false }
            }
        }
    }

    Process {
        id: volume
        property real level: 0
        property bool muted: false
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/([0-9]+(?:\.[0-9]+)?)/)
                if (match) volume.level = Number(match[1])
                volume.muted = text.includes("MUTED")
            }
        }
    }
    Timer {
        id: refresh
        interval: 500; repeat: UiState.volumeOpen; running: UiState.volumeOpen
        onTriggered: volume.running = true
        onRunningChanged: if (running) volume.running = true
    }
}
