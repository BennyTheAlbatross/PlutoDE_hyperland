import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: root

    property var starConfig: ({
        enabled: true,
        star_count: 180,
        speed: 0.085,
        trail_length: 0.020,
        brightness: 0.78,
        frames_per_second: 30,
        spawn_radius: 0.62,
        center_drift: 0.025,
        planet_max_screen_fraction: 0.80,
        planet_sizes: { default: 480, mercury: 640, jupiter: 560, saturn: 640 }
    })

    Process {
        running: true
        command: ["lua",
            Quickshell.env("HOME") + "/.config/hypr/scripts/read-starfield-config.lua",
            Quickshell.env("HOME") + "/.config/hypr/starfield.lua"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const loaded = JSON.parse(text)
                    root.starConfig = Object.assign({}, root.starConfig, loaded)
                } catch (error) {
                    console.warn("Could not load starfield.lua:", error)
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: background
            required property var modelData
            screen: modelData
            anchors { top: true; right: true; bottom: true; left: true }
            exclusionMode: ExclusionMode.Ignore
            aboveWindows: false
            color: Theme.background

            readonly property var monitor: Hyprland.monitorFor(screen)
            readonly property int workspaceId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
            property bool firstLayerActive: true

            function planetName(id) {
                const names = ["", "mercury", "venus", "earth", "mars", "jupiter", "saturn", "uranus", "neptune", "pluto"]
                return id >= 1 && id <= 9 ? names[id] : ""
            }

            function planetFor(id) {
                const name = planetName(id)
                return name ? "file://" + Quickshell.env("HOME") + "/Pictures/plutode/overlays/" + name + ".png" : ""
            }

            function planetSize(id) {
                const name = planetName(id)
                const sizes = root.starConfig.planet_sizes || {}
                const preferred = sizes[name] || sizes.default || 480
                const fraction = Math.max(0.1, Math.min(1, root.starConfig.planet_max_screen_fraction || 0.80))
                return Math.min(preferred, Math.max(1, Math.min(width, height - 32)) * fraction)
            }

            function crossfade(id) {
                const next = planetFor(id)
                if (firstLayerActive) {
                    second.source = next
                    second.planetId = id
                    second.opacity = next ? 1 : 0
                    first.opacity = 0
                } else {
                    first.source = next
                    first.planetId = id
                    first.opacity = next ? 1 : 0
                    second.opacity = 0
                }
                firstLayerActive = !firstLayerActive
            }

            property bool swiping: false
            property int swipeWorkspace: workspaceId
            property real swipeOffset: 0
            onWorkspaceIdChanged: if (!swiping) crossfade(workspaceId)

            Connections {
                target: Hyprland
                function onRawEvent(event) {
                    if (event.name !== "custom" || !event.data.startsWith("pluto-workspace,")) return
                    const parts = event.data.split(",")
                    if (parts[3] !== background.screen.name) return
                    if (parts[1] === "start") {
                        swipeSettle.stop()
                        background.swipeWorkspace = Number(parts[2])
                        background.swipeOffset = 0
                        background.swiping = true
                    } else if (parts[1] === "update" && background.swiping) {
                        background.swipeOffset = Number(parts[4])
                    } else if (parts[1] === "finish" && background.swiping) {
                        swipeSettle.to = Number(parts[4])
                        swipeSettle.start()
                    }
                }
            }
            NumberAnimation {
                id: swipeSettle
                target: background; property: "swipeOffset"
                duration: 180; easing.type: Easing.OutCubic
                onFinished: {
                    first.source = background.planetFor(background.workspaceId)
                    first.planetId = background.workspaceId
                    first.opacity = first.source.toString() ? 1 : 0
                    second.opacity = 0
                    background.firstLayerActive = true
                    background.swiping = false
                }
            }

            Starfield {
                anchors.fill: parent
                config: root.starConfig
            }

            Item {
                anchors.fill: parent
                visible: background.swiping
                clip: true
                Repeater {
                    model: [-1, 0, 1]
                    Image {
                        required property int modelData
                        readonly property int planetId: ((background.swipeWorkspace - 1 + modelData + 10) % 10) + 1
                        width: background.planetSize(planetId); height: width
                        x: (background.width - width) / 2 + (modelData + background.swipeOffset) * background.width
                        y: (background.height - height) / 2
                        source: background.planetFor(planetId)
                        fillMode: Image.PreserveAspectFit
                        cache: true
                    }
                }
            }

            Image {
                id: first
                visible: !background.swiping
                anchors.centerIn: parent
                source: background.planetFor(background.workspaceId)
                property int planetId: background.workspaceId
                width: background.planetSize(planetId)
                height: width
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
                opacity: source.toString() ? 1 : 0
                Behavior on opacity { enabled: !background.swiping; NumberAnimation { duration: 550; easing.type: Easing.InOutCubic } }
            }
            Image {
                id: second
                visible: !background.swiping
                property int planetId: background.workspaceId
                width: background.planetSize(planetId)
                height: width
                anchors.centerIn: parent
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
                opacity: 0
                Behavior on opacity { enabled: !background.swiping; NumberAnimation { duration: 550; easing.type: Easing.InOutCubic } }
            }
        }
    }
}
