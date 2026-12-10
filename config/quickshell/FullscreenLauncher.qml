import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

Scope {
    id: launcher

    property real progress: 0
    property real gestureStart: 0
    property real gestureDistance: 0
    property real lastDelta: 0
    property bool dragging: false
    property bool gestureEnabled: true
    property string selectedCategory: "All"
    readonly property var categories: [
        { name: "All", tags: [] },
        { name: "Internet", tags: ["Network", "WebBrowser", "Email", "Chat"] },
        { name: "Office", tags: ["Office", "WordProcessor", "Spreadsheet", "Presentation"] },
        { name: "Development", tags: ["Development", "IDE", "TextEditor"] },
        { name: "Graphics", tags: ["Graphics", "Photography", "2DGraphics", "3DGraphics"] },
        { name: "Media", tags: ["AudioVideo", "Audio", "Video", "Music", "Player"] },
        { name: "Games", tags: ["Game"] },
        { name: "System", tags: ["System", "Settings", "Utility", "FileManager", "TerminalEmulator"] }
    ]

    function clamp(value) {
        return Math.max(0, Math.min(1, value))
    }

    function categoryMatches(entry) {
        if (selectedCategory === "All")
            return true
        const group = categories.find(item => item.name === selectedCategory)
        if (!group)
            return true
        return group.tags.some(tag => entry.categories.includes(tag))
    }

    function settle(open) {
        dragging = false
        if (open) {
            UiState.closePopups()
            UiState.codexOpen = false
        }
        UiState.fullscreenLauncherOpen = open
        settleAnimation.to = open ? 1 : 0
        settleAnimation.start()
    }

    IpcHandler {
        target: "shellGestures"
        function up(): void {
            if (UiState.overviewOpen) UiState.overviewOpen = false
            else launcher.settle(true)
        }
        function down(): void {
            if (UiState.fullscreenLauncherOpen) launcher.settle(false)
            else {
                UiState.closePopups()
                UiState.codexOpen = false
                UiState.overviewOpen = true
            }
        }
    }

    IpcHandler {
        target: "fullscreenLauncher"
        function toggle(): void { launcher.settle(!UiState.fullscreenLauncherOpen) }
        function open(): void { launcher.settle(true) }
        function close(): void { launcher.settle(false) }
    }

    Connections {
        target: UiState
        function onFullscreenLauncherOpenChanged() {
            settleAnimation.to = UiState.fullscreenLauncherOpen ? 1 : 0
            settleAnimation.start()
        }
    }

    NumberAnimation {
        id: settleAnimation
        target: launcher
        property: "progress"
        duration: 220
        easing.type: Easing.OutCubic
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("pluto-launcher,"))
                return

            const fields = event.data.split(",")
            const phase = fields[1]
            if (phase === "start") {
                launcher.gestureEnabled = !UiState.overviewOpen
                if (!launcher.gestureEnabled)
                    return
                settleAnimation.stop()
                launcher.dragging = true
                launcher.gestureStart = launcher.progress
                launcher.gestureDistance = 0
                launcher.lastDelta = 0
            } else if (phase === "update") {
                if (!launcher.gestureEnabled)
                    return
                const delta = Number(fields[2])
                if (!isNaN(delta)) {
                    launcher.gestureDistance += delta
                    launcher.lastDelta = delta
                    launcher.progress = launcher.clamp(launcher.gestureStart - launcher.gestureDistance / 360)
                }
            } else if (phase === "finish") {
                if (!launcher.gestureEnabled)
                    return
                const cancelled = fields[2] === "true"
                if (cancelled)
                    launcher.settle(launcher.gestureStart >= 0.5)
                else if (Math.abs(launcher.gestureDistance) > 35)
                    launcher.settle(launcher.gestureDistance < 0)
                else
                    launcher.settle(launcher.progress >= 0.5)
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: overlay
            required property var modelData
            screen: modelData
            anchors { top: true; right: true; bottom: true; left: true }
            margins { top: 32 }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: launcher.progress > 0.98
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None
            visible: launcher.progress > 0.001
            color: "transparent"

            Rectangle {
                id: surface
                width: parent.width
                height: parent.height
                y: parent.height * (1 - launcher.progress)
                color: Theme.face
                border.width: 2
                border.color: Theme.shadow

                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: 2
                    color: Theme.light
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: "PROGRAMS"
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 20
                            font.bold: true
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 2
                            color: Theme.shadow
                        }

                        PlutoButton {
                            text: "Close"
                            onClicked: launcher.settle(false)
                        }
                    }

                    TextField {
                        id: search
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        placeholderText: "Type to search programs..."
                        color: Theme.ink
                        placeholderTextColor: Theme.shadow
                        selectionColor: Theme.teal
                        selectedTextColor: Theme.light
                        font.family: Theme.font
                        font.pixelSize: 14
                        leftPadding: 12
                        rightPadding: 12
                        background: Rectangle {
                            color: Theme.inputBackground
                            border.width: 2
                            border.color: search.activeFocus ? Theme.teal : Theme.ink
                        }
                        Keys.onEscapePressed: launcher.settle(false)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Repeater {
                            model: launcher.categories

                            PlutoButton {
                                required property var modelData
                                Layout.fillWidth: true
                                text: modelData.name
                                buttonColor: launcher.selectedCategory === modelData.name
                                    ? Theme.teal : Theme.face
                                textColor: launcher.selectedCategory === modelData.name
                                    ? Theme.light : Theme.ink
                                onClicked: {
                                    launcher.selectedCategory = modelData.name
                                    grid.positionViewAtBeginning()
                                }
                            }
                        }
                    }

                    GridView {
                        id: grid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cellWidth: Math.max(132, width / Math.max(1, Math.floor(width / 150)))
                        cellHeight: 116
                        boundsBehavior: Flickable.StopAtBounds
                        model: DesktopEntries.applications.values.filter(entry => {
                            if (entry.noDisplay)
                                return false
                            if (!launcher.categoryMatches(entry))
                                return false
                            const needle = search.text.toLowerCase().trim()
                            return needle.length === 0
                                || entry.name.toLowerCase().includes(needle)
                                || entry.genericName.toLowerCase().includes(needle)
                                || entry.keywords.join(" ").toLowerCase().includes(needle)
                        }).sort((a, b) => a.name.localeCompare(b.name))

                        delegate: Item {
                            required property var modelData
                            width: grid.cellWidth
                            height: grid.cellHeight

                            Button {
                                id: appButton
                                anchors.fill: parent
                                anchors.margins: 5
                                hoverEnabled: true
                                onClicked: {
                                    modelData.execute()
                                    launcher.progress = 0
                                    UiState.fullscreenLauncherOpen = false
                                    search.text = ""
                                }
                                contentItem: Column {
                                    anchors.centerIn: parent
                                    width: parent.width - 16
                                    spacing: 7

                                    Image {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 54
                                        height: 54
                                        source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                                        sourceSize: Qt.size(54, 54)
                                        fillMode: Image.PreserveAspectFit
                                    }

                                    Text {
                                        width: parent.width
                                        text: modelData.name
                                        color: appButton.hovered || appButton.activeFocus ? Theme.light : Theme.ink
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                        font.family: Theme.font
                                        font.pixelSize: 12
                                    }
                                }
                                background: Rectangle {
                                    color: appButton.down ? Qt.darker(Theme.teal, 1.15)
                                        : appButton.hovered || appButton.activeFocus ? Theme.teal : Theme.face
                                    border.width: 2
                                    border.color: Theme.shadow
                                    Rectangle {
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
                                        height: 1
                                        color: appButton.down ? Theme.shadow : Theme.light
                                    }
                                    Rectangle {
                                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 1 }
                                        width: 1
                                        color: appButton.down ? Theme.shadow : Theme.light
                                    }
                                    Rectangle {
                                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                                        height: 1
                                        color: appButton.down ? Theme.light : Theme.shadow
                                    }
                                    Rectangle {
                                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 1 }
                                        width: 1
                                        color: appButton.down ? Theme.light : Theme.shadow
                                    }
                                }
                            }
                        }

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }
                    }
                }
            }
        }
    }
}
