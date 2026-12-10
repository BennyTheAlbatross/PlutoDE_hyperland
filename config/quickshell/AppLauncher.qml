import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: launcher

    signal searchResetRequested()
    signal searchFocusRequested()

    property real progress: 0
    property string query: ""
    property string mode: "apps"
    property int selectedIndex: 0
    property var recentIds: []
    property var visibleWindowRecents: []
    readonly property string homePath: Quickshell.env("HOME") || ""
    readonly property string repoPath: homePath + "/plutoDE-hyprland"
    readonly property string dotfilesPath: homePath + "/src/dotfiles"
    readonly property var configOptions: [
        { title: "Theme picker", command: ["python3", repoPath + "/scripts/switch_theme.py"], icon: "preferences-desktop-theme" },
        { title: "Pluto DE repository", path: repoPath, directory: true, icon: "folder" },
        { title: "Dotfiles repository", path: dotfilesPath, directory: true, icon: "folder" },
        { title: "Hyprland configuration", path: repoPath + "/config/hypr/hyprland.lua", directory: false, icon: "text-x-generic" },
        { title: "Quickshell configuration", path: repoPath + "/config/quickshell/shell.qml", directory: false, icon: "text-x-generic" },
        { title: "Rofi configuration", path: repoPath + "/config/rofi/plutode.rasi", directory: false, icon: "text-x-generic" },
        { title: "Universal theme", path: repoPath + "/themes/pluto.toml", directory: false, icon: "preferences-desktop-theme" },
        { title: "Command centre settings", path: repoPath + "/config/plutode/menu.toml", directory: false, icon: "text-x-generic" },
        { title: "Neovim configuration", path: dotfilesPath + "/nvim", directory: true, icon: "text-editor" },
        { title: "tmux configuration", path: dotfilesPath + "/.tmux.conf", directory: false, icon: "text-x-generic" },
        { title: "Yazi configuration", path: dotfilesPath + "/yazi", directory: true, icon: "system-file-manager" },
        { title: "Keybindings", path: repoPath + "/KEYBINDINGS.md", directory: false, icon: "input-keyboard" },
        { title: "Architecture documentation", path: repoPath + "/docs/ARCHITECTURE.md", directory: false, icon: "text-x-generic" },
        { title: "Agent instructions", path: repoPath + "/AGENTS.md", directory: false, icon: "text-x-generic" },
        { title: "Deployment scripts", path: repoPath + "/scripts", directory: true, icon: "folder" }
    ]
    readonly property var applications: {
        const unique = new Map()
        for (const entry of DesktopEntries.applications.values) {
            // DesktopEntries omits Hidden/NoDisplay entries and resolves XDG
            // sources; de-duplicate IDs defensively before rendering the list.
            if (!entry || entry.noDisplay || !entry.name || !entry.id)
                continue
            const id = String(entry.id).toLowerCase()
            if (!unique.has(id))
                unique.set(id, entry)
        }
        return Array.from(unique.values()).sort((a, b) => a.name.localeCompare(b.name))
    }
    readonly property var filteredApplications: {
        const needle = query.trim().toLocaleLowerCase()
        if (!needle)
            return applications
        return applications.filter(entry =>
            String(entry.name || "").toLocaleLowerCase().includes(needle)
            || String(entry.genericName || "").toLocaleLowerCase().includes(needle)
            || String(entry.comment || "").toLocaleLowerCase().includes(needle)
            || (entry.keywords || []).join(" ").toLocaleLowerCase().includes(needle))
    }
    readonly property var recentApplications: {
        const recent = []
        for (const id of recentIds) {
            const app = applications.find(entry => entry.id === id)
            if (app && !recent.some(item => item.id === app.id))
                recent.push(app)
        }
        for (const window of visibleWindowRecents) {
            if (!recent.some(item => item.id === window.id))
                recent.push(window)
        }
        return recent.slice(0, 3)
    }
    readonly property var visibleEntries: mode === "config"
        ? configOptions.filter(entry => {
            const needle = query.trim().toLocaleLowerCase()
            return !needle || entry.title.toLocaleLowerCase().includes(needle)
                || String(entry.path || "").toLocaleLowerCase().includes(needle)
        })
        : query.trim().length > 0 ? filteredApplications : recentApplications
    readonly property int resultsHeight: 18 + (mode === "config"
        ? Math.max(1, Math.min(visibleEntries.length, 7))
        : query.trim().length > 0
            ? Math.max(1, Math.min(visibleEntries.length, 5))
            : Math.max(1, recentApplications.length)) * 38

    function toggleMode() {
        mode = mode === "config" ? "apps" : "config"
        query = ""
        selectedIndex = 0
        searchResetRequested()
        searchFocusRequested()
    }

    function updateRecent(id) {
        if (!id)
            return
        recentIds = [id].concat(recentIds.filter(item => item !== id)).slice(0, 3)
        recentStore.setText(JSON.stringify(recentIds))
    }

    function openThemePicker() {
        close()
        Quickshell.execDetached(["python3", repoPath + "/scripts/switch_theme.py"])
    }

    function openConfigEntry(entry) {
        if (entry && entry.command) {
            close()
            Quickshell.execDetached(entry.command)
            return
        }
        if (!entry || !entry.path)
            return
        const command = entry.directory
            ? ["alacritty", "-e", "yazi", entry.path]
            : ["alacritty", "-e", "nvim", entry.path]
        Quickshell.execDetached(command)
        close()
    }

    function seedRecentWindows(raw) {
        try {
            const clients = JSON.parse(raw)
                .filter(client => client.mapped && client.focusHistoryID >= 0)
                .sort((a, b) => a.focusHistoryID - b.focusHistoryID)
            const windows = []
            const used = recentApplications.map(entry => entry.id)
            for (const client of clients) {
                const wmClass = String(client.class || "").toLowerCase()
                const app = applications.find(entry => {
                    const id = String(entry.id || "").toLowerCase().replace(/\.desktop$/, "")
                    const name = String(entry.name || "").toLowerCase()
                    return id === wmClass || name === wmClass || id.endsWith("." + wmClass)
                })
                const entry = app || {
                    id: "window:" + String(client.address || client.class),
                    name: String(client.title || client.class || "Open window"),
                    icon: "application-x-executable",
                    windowAddress: client.address || ""
                }
                if (!used.includes(entry.id) && !windows.some(item => item.id === entry.id))
                    windows.push(entry)
                if (recentApplications.length + windows.length >= 3)
                    break
            }
            visibleWindowRecents = windows
        } catch (error) {
            console.warn("Could not read recent application windows:", error)
        }
    }

    function open() {
        mode = "apps"
        query = ""
        selectedIndex = 0
        UiState.toggleLauncher(true, true)
        searchResetRequested()
        settleAnimation.to = 1
        settleAnimation.start()
    }

    function close(fromSuperChord = false) {
        UiState.toggleLauncher(false, fromSuperChord)
        settleAnimation.to = 0
        settleAnimation.start()
    }

    function toggle() {
        if (UiState.launcherOpen)
            close(true)
        else
            open()
    }

    function launchSelected() {
        if (selectedIndex < 0 || selectedIndex >= visibleEntries.length)
            return
        const entry = visibleEntries[selectedIndex]
        if (mode === "config") {
            openConfigEntry(entry)
            return
        }
        if (entry.windowAddress) {
            Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + entry.windowAddress])
            close()
            return
        }
        const app = entry
        updateRecent(app.id)
        app.execute()
        close()
    }

    function moveSelection(delta) {
        const count = visibleEntries.length
        if (!count) {
            selectedIndex = 0
            return
        }
        selectedIndex = (selectedIndex + delta + count) % count
    }

    FileView {
        id: recentStore
        path: Quickshell.statePath("launcher-recent-apps.json")
        blockLoading: true
        Component.onCompleted: {
            try {
                const saved = JSON.parse(text() || "[]")
                if (Array.isArray(saved))
                    launcher.recentIds = saved.filter(id => typeof id === "string").slice(0, 3)
            } catch (error) {
                launcher.recentIds = []
            }
        }
    }

    Process {
        id: recentWindows
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: launcher.seedRecentWindows(text)
        }
        Component.onCompleted: running = true
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle() }
        function open(): void { launcher.open() }
        function close(): void { launcher.close() }
    }

    NumberAnimation {
        id: settleAnimation
        target: launcher
        property: "progress"
        duration: 180
        easing.type: Easing.OutCubic
        onFinished: if (UiState.launcherOpen) launcher.searchFocusRequested()
    }

    Connections {
        target: UiState
        function onLauncherOpenChanged() {
            if (!UiState.launcherOpen && launcher.progress > 0) {
                settleAnimation.to = 0
                settleAnimation.start()
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: overlay
            required property var modelData
            screen: modelData
            readonly property bool activeScreen: Hyprland.focusedMonitor
                ? Hyprland.focusedMonitor.name === modelData.name
                : Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name
            anchors { top: true; right: true; bottom: true; left: true }
            margins { top: 32 }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: launcher.progress > 0.96 && activeScreen
                ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            visible: launcher.progress > 0.001
            color: "transparent"

            Connections {
                target: launcher
                function onSearchResetRequested() {
                    if (overlay.activeScreen)
                        search.text = ""
                }
                function onSearchFocusRequested() {
                    if (overlay.activeScreen)
                        Qt.callLater(() => search.forceActiveFocus())
                }
            }

            Rectangle {
                id: surface
                width: Math.min(parent.width - 32, 660)
                height: 68 + launcher.resultsHeight
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 24
                transform: Translate { y: (1 - launcher.progress) * -18 }
                color: Theme.face
                border.width: 2
                border.color: Theme.shadow

                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: 1
                    color: Theme.shadow
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        TextField {
                            id: search
                            Layout.fillWidth: true
                            Layout.preferredHeight: 40
                            placeholderText: launcher.mode === "config"
                                ? "Search configuration…" : "Search applications…"
                            color: Theme.ink
                            placeholderTextColor: Theme.light
                            selectionColor: Theme.selection
                            selectedTextColor: Theme.selectionText
                            font.family: Theme.font
                            font.pixelSize: 13
                            leftPadding: 10
                            rightPadding: 10
                            background: Rectangle {
                                color: Theme.inputBackground
                                border.width: 2
                                border.color: search.activeFocus ? Theme.teal : Theme.dark
                            }
                            onTextChanged: {
                                launcher.query = text
                                launcher.selectedIndex = 0
                                appList.positionViewAtBeginning()
                            }
                            Keys.onEscapePressed: {
                                if (launcher.mode === "config") {
                                    if (launcher.query.length > 0) {
                                        launcher.query = ""
                                        launcher.searchResetRequested()
                                    } else {
                                        launcher.toggleMode()
                                    }
                                } else if (launcher.query.length > 0) {
                                    launcher.query = ""
                                    launcher.searchResetRequested()
                                } else {
                                    launcher.close()
                                }
                            }
                            Keys.onDownPressed: launcher.moveSelection(1)
                            Keys.onUpPressed: launcher.moveSelection(-1)
                            Keys.onReturnPressed: launcher.launchSelected()
                            Keys.onEnterPressed: launcher.launchSelected()
                            Keys.onTabPressed: launcher.toggleMode()
                        }

                        PlutoButton {
                            Layout.preferredHeight: 40
                            text: "Theme"
                            onClicked: launcher.openThemePicker()
                        }

                        PlutoButton {
                            Layout.preferredHeight: 40
                            text: launcher.mode === "config" ? "Apps" : "Config"
                            onClicked: launcher.toggleMode()
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 12
                        text: launcher.mode === "config" ? "CONFIGURATION"
                            : launcher.query.trim().length > 0 ? "APPLICATIONS" : "RECENT APPS"
                        color: Theme.shadow
                        font.family: Theme.font
                        font.pixelSize: 9
                    }

                    ListView {
                        id: appList
                        Layout.fillWidth: true
                        Layout.preferredHeight: launcher.resultsHeight - 18
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        model: launcher.visibleEntries
                        currentIndex: launcher.selectedIndex
                        onCurrentIndexChanged: {
                            if (currentIndex >= 0)
                                positionViewAtIndex(currentIndex, ListView.Contain)
                        }

                        delegate: Button {
                            id: appButton
                            required property var modelData
                            required property int index
                            width: appList.width - 12
                            height: 36
                            hoverEnabled: true
                            highlighted: launcher.selectedIndex === index
                            onHoveredChanged: if (hovered) launcher.selectedIndex = index
                            onClicked: {
                                launcher.selectedIndex = index
                                launcher.launchSelected()
                            }

                            contentItem: RowLayout {
                                spacing: 8
                                Image {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    source: Quickshell.iconPath(modelData.icon || "application-x-executable", "application-x-executable")
                                    sourceSize: Qt.size(22, 22)
                                    fillMode: Image.PreserveAspectFit
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: launcher.mode === "config" ? modelData.title : modelData.name
                                        color: appButton.highlighted ? Theme.selectionText : Theme.ink
                                        elide: Text.ElideRight
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: launcher.mode === "config"
                                        text: launcher.mode === "config" ? (modelData.path || "Choose Neon or Classic") : ""
                                        color: appButton.highlighted ? Theme.selectionText : Theme.light
                                        elide: Text.ElideMiddle
                                        font.family: Theme.font
                                        font.pixelSize: 8
                                    }
                                }
                                Text {
                                    text: index === launcher.selectedIndex ? "↵" : ""
                                    color: appButton.highlighted ? Theme.selectionText : Theme.light
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                }
                            }
                            background: Rectangle {
                                color: appButton.down ? Qt.darker(Theme.selection, 1.15)
                                    : appButton.highlighted ? Theme.selection : "transparent"
                                border.width: appButton.highlighted ? 1 : 0
                                border.color: Theme.shadow
                            }
                        }

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            visible: launcher.mode === "config"
                                ? launcher.visibleEntries.length > 7
                                : launcher.visibleEntries.length > 5
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: launcher.visibleEntries.length === 0
                            text: launcher.mode === "config" ? "No matching configuration entries"
                                : launcher.query.trim().length > 0 ? "No matching applications" : "No recent apps yet"
                            color: Theme.shadow
                            font.family: Theme.font
                        }
                    }

                }
            }

            MouseArea {
                anchors.fill: parent
                z: -1
                onClicked: launcher.close()
            }
        }
    }
}
