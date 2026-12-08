import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: visualizer

    anchors {
        bottom: true
        left: true
        right: true
    }

    implicitHeight: 140
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {}

    property var spectrum: Array(64).fill(0)

    Process {
        command: [
            "cava",
            "-p",
            Quickshell.env("HOME") + "/.config/cava/quickshell.conf"
        ]

        running: true

        stdout: SplitParser {
            onRead: data => {
                visualizer.spectrum = data
                    .split(";")
                    .filter(v => v.trim() !== "")
                    .map(v => Number(v))
            }
        }
    }

    Row {
        anchors.fill: parent
        spacing: 3

        Repeater {
            model: 64

            Rectangle {
                required property int index

                width: (visualizer.width - 63 * 3) / 64

                height: Math.max(
                    0,
                    (visualizer.spectrum[index] || 0) / 100
                    * visualizer.height
                )

                anchors.bottom: parent.bottom
                radius: 2
                opacity: 0.65

                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: Theme.visualizerHigh
                    }
                    GradientStop {
                        position: 0.5
                        color: Theme.visualizerMid
                    }
                    GradientStop {
                        position: 1.0
                        color: Theme.visualizerLow
                    }
                }

                Behavior on height {
                    NumberAnimation {
                        duration: 65
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }
    }
}
