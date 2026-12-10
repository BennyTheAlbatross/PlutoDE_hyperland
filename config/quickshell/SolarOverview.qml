import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

Scope {
    id: overview

    property real progress: 0
    property real gestureStart: 0
    property real gestureDistance: 0
    property bool gestureEnabled: true

    readonly property var planets: [
        { id: 1, name: "Mercury", image: "mercury" },
        { id: 2, name: "Venus", image: "venus" },
        { id: 3, name: "Earth", image: "earth" },
        { id: 4, name: "Mars", image: "mars" },
        { id: 5, name: "Jupiter", image: "jupiter" },
        { id: 6, name: "Saturn", image: "saturn" },
        { id: 7, name: "Uranus", image: "uranus" },
        { id: 8, name: "Neptune", image: "neptune" },
        { id: 9, name: "Pluto", image: "pluto" }
    ]

    function clamp(value) {
        return Math.max(0, Math.min(1, value))
    }

    function workspaceFor(id) {
        return Hyprland.workspaces.values.find(workspace => workspace.id === id) || null
    }

    function appName(toplevel) {
        if (!toplevel)
            return ""
        const details = toplevel.lastIpcObject || {}
        const waylandId = toplevel.wayland ? toplevel.wayland.appId : ""
        const raw = String(waylandId || details.class || details.initialClass || "").replace(/\.desktop$/i, "")
        if (!raw)
            return "Application"
        const leaf = raw.includes(".") ? raw.split(".").pop() : raw
        return leaf.replace(/[-_]+/g, " ").replace(/\b\w/g, letter => letter.toUpperCase())
    }

    function appIcon(toplevel) {
        if (!toplevel)
            return Quickshell.iconPath("application-x-executable")
        const details = toplevel.lastIpcObject || {}
        const waylandId = toplevel.wayland ? toplevel.wayland.appId : ""
        const raw = String(waylandId || details.class || details.initialClass || "").replace(/\.desktop$/i, "")
        const entry = DesktopEntries.heuristicLookup(raw)
        return entry ? Quickshell.iconPath(entry.icon, "application-x-executable")
                     : Quickshell.iconPath(raw.toLowerCase(), "application-x-executable")
    }

    function settle(open) {
        UiState.overviewOpen = open
        settleAnimation.to = open ? 1 : 0
        settleAnimation.start()
    }

    function open() {
        UiState.closePopups()
        UiState.codexOpen = false
        settle(true)
    }

    IpcHandler {
        target: "overview"
        function toggle(): void {
            if (UiState.overviewOpen) overview.settle(false)
            else overview.open()
        }
        function open(): void { overview.open() }
        function close(): void { overview.settle(false) }
    }

    Connections {
        target: UiState
        function onOverviewOpenChanged() {
            settleAnimation.to = UiState.overviewOpen ? 1 : 0
            settleAnimation.start()
        }
    }

    function visit(id) {
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")
        settle(false)
    }

    NumberAnimation {
        id: settleAnimation
        target: overview
        property: "progress"
        duration: 240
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
                overview.gestureEnabled = !UiState.launcherOpen
                if (!overview.gestureEnabled)
                    return
                settleAnimation.stop()
                overview.gestureStart = overview.progress
                overview.gestureDistance = 0
            } else if (phase === "update") {
                if (!overview.gestureEnabled)
                    return
                const delta = Number(fields[2])
                if (!isNaN(delta)) {
                    overview.gestureDistance += delta
                    overview.progress = overview.clamp(overview.gestureStart + overview.gestureDistance / 360)
                }
            } else if (phase === "finish") {
                if (!overview.gestureEnabled)
                    return
                const cancelled = fields[2] === "true"
                if (cancelled)
                    overview.settle(overview.gestureStart >= 0.5)
                else if (Math.abs(overview.gestureDistance) > 35)
                    overview.settle(overview.gestureDistance > 0)
                else
                    overview.settle(overview.progress >= 0.5)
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
            WlrLayershell.keyboardFocus: overview.progress > 0.98
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None
            visible: overview.progress > 0.001
            color: "transparent"

            Rectangle {
                width: parent.width
                height: parent.height
                y: -height * (1 - overview.progress)
                color: "#050a18"

                Image {
                    anchors.fill: parent
                    source: "file://" + Quickshell.env("HOME") + "/Pictures/plutode/starfield.png"
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.72
                }

                Rectangle {
                    anchors.fill: parent
                    color: "#50000000"
                }

                ColumnLayout {
                    id: universe
                    width: parent.width - 48
                    height: parent.height - 32
                    anchors.centerIn: parent
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true

                        Column {
                            Text {
                                text: "THE SOLAR SYSTEM"
                                color: Theme.light
                                font.family: Theme.font
                                font.pixelSize: 22
                                font.bold: true
                            }
                            Text {
                                text: "Occupied planetary workspaces  •  empty orbits stay blank"
                                color: Theme.separator
                                font.family: Theme.font
                                font.pixelSize: 11
                            }
                        }

                        Item { Layout.fillWidth: true }

                        PlutoButton {
                            text: "Return"
                            onClicked: overview.settle(false)
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 3
                        rowSpacing: 10
                        columnSpacing: 10

                        Repeater {
                            model: overview.planets

                            Button {
                                id: planetButton
                                required property var modelData
                                readonly property var workspace: overview.workspaceFor(modelData.id)
                                readonly property var windows: workspace ? workspace.toplevels.values : []
                                readonly property bool active: Hyprland.focusedWorkspace
                                    && Hyprland.focusedWorkspace.id === modelData.id
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                opacity: windows.length > 0 ? 1 : 0
                                enabled: windows.length > 0
                                hoverEnabled: true
                                onClicked: overview.visit(modelData.id)

                                background: Rectangle {
                                    color: "#101522"
                                    border.width: planetButton.active ? 3 : 2
                                    border.color: planetButton.active || planetButton.hovered
                                        ? Theme.teal : Theme.shadow

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 3
                                        source: "file://" + Quickshell.env("HOME")
                                            + "/Pictures/plutode/rendered/" + modelData.image + ".png"
                                        fillMode: Image.PreserveAspectCrop
                                        opacity: planetButton.windows.length > 0 ? 0.38 : 1
                                    }

                                    Item {
                                        id: liveDesktop
                                        anchors {
                                            fill: parent
                                            margins: 7
                                            bottomMargin: Math.min(60, parent.height * 0.34)
                                        }
                                        clip: true
                                        readonly property int columns: planetButton.windows.length <= 1 ? 1 : 2
                                        readonly property int rows: Math.max(1,
                                            Math.ceil(Math.min(planetButton.windows.length, 4) / columns))

                                        Repeater {
                                            model: planetButton.windows.slice(0, 4)

                                            Rectangle {
                                                id: windowPreview
                                                required property var modelData
                                                required property int index
                                                readonly property int column: index % liveDesktop.columns
                                                readonly property int row: Math.floor(index / liveDesktop.columns)
                                                x: column * liveDesktop.width / liveDesktop.columns + 2
                                                y: row * liveDesktop.height / liveDesktop.rows + 2
                                                width: liveDesktop.width / liveDesktop.columns - 4
                                                height: liveDesktop.height / liveDesktop.rows - 4
                                                color: "#202020"
                                                border.width: modelData.activated ? 2 : 1
                                                border.color: modelData.urgent ? Theme.urgent
                                                    : modelData.activated ? Theme.teal : Theme.dark
                                                clip: true

                                                ScreencopyView {
                                                    anchors.fill: parent
                                                    anchors.margins: windowPreview.border.width
                                                    captureSource: modelData.wayland
                                                    live: overview.progress > 0.02
                                                    paintCursor: false
                                                }

                                                Rectangle {
                                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                                    height: 18
                                                    color: "#d0000000"
                                                    Text {
                                                        anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
                                                        text: overview.appName(modelData)
                                                        color: Theme.light
                                                        verticalAlignment: Text.AlignVCenter
                                                        elide: Text.ElideRight
                                                        font.family: Theme.font
                                                        font.pixelSize: 9
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 3 }
                                        height: Math.min(56, parent.height * 0.32)
                                        color: "#d0a8a8a8"
                                        border.width: 1
                                        border.color: Theme.shadow

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 6
                                            spacing: 7

                                            Rectangle {
                                                implicitWidth: 28
                                                implicitHeight: 28
                                                color: planetButton.active ? Theme.teal : Theme.face
                                                border.width: 1
                                                border.color: Theme.shadow
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.id
                                                    color: planetButton.active ? Theme.ink : Theme.ink
                                                    font.family: Theme.font
                                                    font.bold: true
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1
                                                Text {
                                                    Layout.fillWidth: true
                                                    text: modelData.name
                                                    color: Theme.ink
                                                    font.family: Theme.font
                                                    font.bold: true
                                                    font.pixelSize: 13
                                                }
                                                Text {
                                                    Layout.fillWidth: true
                                                    text: planetButton.windows.length === 0
                                                        ? "Empty orbit"
                                                        : planetButton.windows.length + (planetButton.windows.length === 1 ? " program" : " programs")
                                                    color: Theme.ink
                                                    opacity: 0.72
                                                    font.family: Theme.font
                                                    font.pixelSize: 10
                                                }
                                            }

                                            Repeater {
                                                model: planetButton.windows.slice(0, 4)
                                                Image {
                                                    required property var modelData
                                                    width: 24
                                                    height: 24
                                                    source: overview.appIcon(modelData)
                                                    sourceSize: Qt.size(24, 24)
                                                    fillMode: Image.PreserveAspectFit
                                                    ToolTip.visible: appHover.hovered
                                                    ToolTip.text: overview.appName(modelData)
                                                    HoverHandler { id: appHover }
                                                }
                                            }

                                            Text {
                                                visible: planetButton.windows.length > 4
                                                text: "+" + (planetButton.windows.length - 4)
                                                color: Theme.ink
                                                font.family: Theme.font
                                                font.bold: true
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: planetButton.active
                                        anchors { top: parent.top; right: parent.right; margins: 8 }
                                        width: activeLabel.implicitWidth + 12
                                        height: 22
                                        color: Theme.teal
                                        border.width: 1
                                        border.color: Theme.shadow
                                        Text {
                                            id: activeLabel
                                            anchors.centerIn: parent
                                            text: "CURRENT"
                                            color: Theme.light
                                            font.family: Theme.font
                                            font.bold: true
                                            font.pixelSize: 10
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
}
