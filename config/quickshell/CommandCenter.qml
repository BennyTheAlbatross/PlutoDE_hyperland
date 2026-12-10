import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland

Scope {
    id: root
    property var data: ({})
    property real cpu: 0
    property real lastTotal: 0
    property real lastIdle: 0
    property string nowPlaying: ""
    SystemClock { id: cockpitClock; precision: SystemClock.Seconds }
    function run(args) {
        Quickshell.execDetached(args)
        refresh.restart()
    }
    IpcHandler {
        target: "cockpit"
        readonly property bool opened: UiState.commandCenterOpen
        function toggle(): void {
            if (UiState.consumeSuperTap())
                return
            UiState.toggleCommandCenter()
        }
        function openCockpit(): void { if (!UiState.commandCenterOpen) UiState.toggleCommandCenter() }
        function closeCockpit(): void { UiState.commandCenterOpen = false }
    }

    PanelWindow {
        id: cockpit
        // Keep the layer mapped: drawing and input toggle without creating a window.
        visible: true
        screen: Hyprland.focusedMonitor
            ? Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor.name)
            : Quickshell.screens[0]
        anchors { top: true; right: true; bottom: true; left: true }
        margins { top: 32 }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: UiState.commandCenterOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"
        mask: Region {
            width: UiState.commandCenterOpen ? cockpit.width : 0
            height: UiState.commandCenterOpen ? cockpit.height : 0
        }
        readonly property real side: Math.min(width * 0.38, height * 0.56)
        readonly property real leftEdge: (width - side) / 2
        readonly property real topEdge: (height - side) / 2 + 24

        Item {
            anchors.fill: parent
            visible: UiState.commandCenterOpen
            MouseArea { anchors.fill: parent; onClicked: UiState.commandCenterOpen = false }
            Canvas {
                id: beams
                anchors.fill: parent
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset(); ctx.clearRect(0, 0, width, height)
                    const l = cockpit.leftEdge, t = cockpit.topEdge
                    const r = l + cockpit.side, b = t + cockpit.side
                    const lines = [[0,0,l,t],[width,0,r,t],[0,height,l,b],[width,height,r,b],
                        [l,t,r,t],[r,t,r,b],[r,b,l,b],[l,b,l,t]]
                    ctx.lineCap = "square"
                    ctx.lineJoin = "miter"
                    for (const style of [{c:Theme.spaceMetalDark,w:28},{c:Theme.spaceMetalMid,w:24}]) {
                        ctx.strokeStyle = style.c; ctx.lineWidth = style.w
                        ctx.beginPath()
                        for (const line of lines) {
                            ctx.moveTo(line[0],line[1]); ctx.lineTo(line[2],line[3])
                        }
                        ctx.stroke()
                    }
                    // Narrow brushed-metal highlights follow the same geometry.
                    const metal = ctx.createLinearGradient(0,0,width,height)
                    metal.addColorStop(0,Theme.spaceMetalLight)
                    metal.addColorStop(0.35,Theme.spaceMetalMidlight)
                    metal.addColorStop(0.5,Theme.spaceMetalSheen)
                    metal.addColorStop(0.7,Theme.spaceMetalEdge)
                    metal.addColorStop(1,Theme.spaceMetalBase)
                    ctx.strokeStyle = metal; ctx.lineWidth = 20
                    ctx.beginPath()
                    for (const line of lines) {
                        ctx.moveTo(line[0],line[1]); ctx.lineTo(line[2],line[3])
                    }
                    ctx.stroke()
                    ctx.strokeStyle = Theme.spaceStroke; ctx.lineWidth = 1
                    ctx.strokeRect(l-9,t-9,cockpit.side+18,cockpit.side+18)
                    ctx.strokeStyle = Theme.spaceMetalEdge
                    ctx.strokeRect(l+9,t+9,cockpit.side-18,cockpit.side-18)
                }
            }

            CockpitPanel {
                visible: root.nowPlaying.trim().length > 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: cockpit.topEdge - height - 32
                width: Math.min(cockpit.side + 120, parent.width - 80)
                height: 44
                Column {
                    anchors { fill: parent; margins: 5 }
                    spacing: 2
                    CockpitLabel {
                        width: parent.width; text: "NOW PLAYING"
                        color: Theme.teal; font.bold: true; font.pixelSize: 10
                        horizontalAlignment: Text.AlignHCenter
                    }
                    CockpitLabel {
                        width: parent.width; text: root.nowPlaying
                        horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        maximumLineCount: 1; wrapMode: Text.NoWrap
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: root.run(["playerctl","play-pause"]) }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: cockpit.topEdge + 30
                text: Qt.formatDateTime(cockpitClock.date, "ddd dd MMM yyyy  HH:mm:ss").toUpperCase()
                font.family: Theme.font; font.pixelSize: 15; font.bold: true
                color: Theme.spaceGlow; style: Text.Outline; styleColor: Theme.spaceGlowShadow
            }

            CockpitPanel {
                anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 12 }
                width: powerRow.implicitWidth + 20; height: 44
                RowLayout {
                    id: powerRow
                    anchors.centerIn: parent
                    spacing: 6
                    PlutoButton { text: "Power off"; onClicked: root.run(["systemctl","poweroff"]) }
                    PlutoButton { text: "Sleep"; onClicked: root.run(["systemctl","suspend"]) }
                    PlutoButton { text: "Log off"; onClicked: root.run(["hyprctl", "dispatch", "exit"]) }
                    PlutoButton {
                        text: "Arch update"
                        onClicked: root.run(["alacritty","-e","bash","-lc","if command -v yay >/dev/null 2>&1; then yay -Syu; else sudo pacman -Syu; fi; read -r -p 'Press Enter to close…'"])
                    }
                    PlutoButton { text: "×"; onClicked: UiState.commandCenterOpen = false }
                }
            }

            CockpitPanel {
                x: 20
                y: cockpit.topEdge + (cockpit.side - height) / 2
                width: Math.max(210, Math.min(320, cockpit.leftEdge - 60))
                height: audioColumn.implicitHeight + 20
                ColumnLayout {
                    id: audioColumn
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                    spacing: 8
                    CockpitLabel { text: "LIGHT & SOUND"; font.bold: true }
                    CockpitToggle {
                        text: "Night light"; checked: root.data.night === true
                        onClicked: root.run([Quickshell.shellDir + "/../hypr/scripts/night-light.sh","toggle"])
                    }
                    RowLayout {
                        CockpitLabel { text: "Brightness" }
                        Slider {
                            Layout.fillWidth: true; from: 1; to: 100; value: root.data.brightness || 50
                            onMoved: Quickshell.execDetached(["brightnessctl","set",Math.round(value)+"%"])
                        }
                    }
                    CockpitLabel { text: "Sound output" }
                    ComboBox {
                        Layout.fillWidth: true
                        model: root.data.outputs || []
                        textRole: "label"
                        currentIndex: (root.data.outputs || []).findIndex(s => s.name === root.data.defaultOutput)
                        onActivated: root.run(["pactl","set-default-sink",model[index].name])
                    }
                    RowLayout {
                        PlutoButton {
                            text: root.data.muted ? "Unmute" : "Mute"
                            onClicked: root.run(["wpctl","set-mute","@DEFAULT_AUDIO_SINK@","toggle"])
                        }
                        Slider {
                            Layout.fillWidth: true; from: 0; to: 1.5; value: root.data.volume || 0
                            onMoved: Quickshell.execDetached(["wpctl","set-volume","@DEFAULT_AUDIO_SINK@",value.toFixed(2)])
                        }
                        CockpitLabel { text: Math.round((root.data.volume || 0)*100)+"%" }
                    }
                    PlutoButton { text: "Sound settings"; onClicked: root.run(["pavucontrol"]) }
                }
            }

            CockpitPanel {
                anchors.right: parent.right
                anchors.rightMargin: 20
                y: cockpit.topEdge + (cockpit.side - height) / 2
                width: Math.max(210, Math.min(320, cockpit.leftEdge - 60))
                height: networkColumn.implicitHeight + 20
                ColumnLayout {
                    id: networkColumn
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                    spacing: 8
                    CockpitLabel { text: "CONNECTIONS"; font.bold: true }
                    CockpitToggle {
                        text: "Wi-Fi"; checked: root.data.wifi === true
                        onClicked: root.run(["nmcli","radio","wifi",checked ? "on" : "off"])
                    }
                    CockpitLabel { Layout.fillWidth: true; text: root.data.network || "Reading network…"; font.pixelSize: 11 }
                    PlutoButton { text: "Network settings"; onClicked: root.run(["nm-connection-editor"]) }
                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.shadow }
                    CockpitToggle {
                        text: "Bluetooth"; checked: root.data.bluetooth === true
                        onClicked: root.run(["bluetoothctl","power",checked ? "on" : "off"])
                    }
                    CockpitLabel { Layout.fillWidth: true; text: root.data.devices || "No connected devices"; font.pixelSize: 11 }
                    PlutoButton { text: "Bluetooth settings"; onClicked: root.run(["blueman-manager"]) }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: cockpit.topEdge + cockpit.side - 62
                spacing: 18
                Repeater {
                    model: ["CPU " + Math.round(root.cpu) + "%", "RAM " + (root.data.memory || 0) + "%",
                        UPower.displayDevice && UPower.displayDevice.isLaptopBattery
                        ? "BAT " + Math.round(UPower.displayDevice.percentage * 100) + "%" : "BAT —"]
                    Text {
                        required property string modelData
                        text: modelData
                        font.family: Theme.font; font.pixelSize: 15; font.bold: true
                        color: Theme.spaceGlow; style: Text.Outline; styleColor: Theme.spaceGlowShadow
                        Text {
                            anchors.centerIn: parent; text: parent.text
                            font: parent.font; color: Theme.spaceLabel
                            scale: 1.06; z: -1
                        }
                    }
                }
            }

            CockpitPanel {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 }
                width: tailRow.implicitWidth + 22; height: 50
                RowLayout {
                    id: tailRow
                    anchors.centerIn: parent; spacing: 10
                    CockpitToggle {
                        text: "Tailscale"; checked: root.data.tailscale === "Running"
                        onClicked: root.run([Quickshell.shellDir + "/../hypr/scripts/tailscale-action.sh",checked ? "up" : "down"])
                    }
                    CockpitLabel {
                        text: (root.data.tailscale || "Reading…") + (root.data.tailIP ? " · " + root.data.tailIP : "")
                            + " · " + (root.data.tailPeers || 0) + " peers online"
                    }
                }
            }
        }
        Shortcut { sequence: "Escape"; enabled: UiState.commandCenterOpen; onActivated: UiState.commandCenterOpen = false }
    }
    Process {
        id: media
        command: ["sh", "-c", "if [ \"$(playerctl status 2>/dev/null)\" = Playing ]; then playerctl metadata --format '{{ artist }} — {{ title }}' 2>/dev/null; fi"]
        stdout: StdioCollector { onStreamFinished: root.nowPlaying = text.trim() }
    }
    Timer {
        interval: 1000; repeat: true; running: UiState.commandCenterOpen
        onTriggered: media.running = true
        onRunningChanged: if (running) media.running = true
    }
    Process {
        id: telemetry
        command: ["python3",Quickshell.env("HOME") + "/.config/hypr/scripts/cockpit-status.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = JSON.parse(text)
                    const delta = next.cpuTotal - root.lastTotal
                    if (root.lastTotal > 0 && delta > 0)
                        root.cpu = Math.max(0,Math.min(100,100*(1-(next.cpuIdle-root.lastIdle)/delta)))
                    root.lastTotal = next.cpuTotal; root.lastIdle = next.cpuIdle
                    root.data = next
                } catch (error) { console.warn("Cockpit telemetry:",error) }
            }
        }
    }
    Timer {
        interval: 2000; repeat: true; running: UiState.commandCenterOpen
        onTriggered: telemetry.running = true
        onRunningChanged: if (running) telemetry.running = true
    }
    Timer { id: refresh; interval: 500; onTriggered: telemetry.running = true }
    Component.onCompleted: telemetry.running = true
}
