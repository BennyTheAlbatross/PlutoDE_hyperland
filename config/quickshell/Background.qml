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
        planet_sizes: { default: 852, mercury: 1280, jupiter: 1024, saturn: 1280 }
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
            color: "#000000"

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
                return sizes[name] || sizes.default || 852
            }

            function crossfade(id) {
                const next = planetFor(id)
                const size = planetSize(id)
                if (firstLayerActive) {
                    second.source = next
                    second.width = size
                    second.height = size
                    second.opacity = next ? 1 : 0
                    first.opacity = 0
                } else {
                    first.source = next
                    first.width = size
                    first.height = size
                    first.opacity = next ? 1 : 0
                    second.opacity = 0
                }
                firstLayerActive = !firstLayerActive
            }

            onWorkspaceIdChanged: crossfade(workspaceId)

            Starfield {
                anchors.fill: parent
                config: root.starConfig
            }

            Image {
                id: first
                anchors.centerIn: parent
                source: background.planetFor(background.workspaceId)
                width: background.planetSize(background.workspaceId)
                height: width
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
                opacity: source.toString() ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 550; easing.type: Easing.InOutCubic } }
            }
            Image {
                id: second
                anchors.centerIn: parent
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
                opacity: 0
                Behavior on opacity { NumberAnimation { duration: 550; easing.type: Easing.InOutCubic } }
            }
        }
    }
}
