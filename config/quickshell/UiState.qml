pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool powerOpen: false
    property bool volumeOpen: false
    property bool calendarOpen: false
    property bool commandCenterOpen: false
    property bool fullscreenLauncherOpen: false
    property bool launcherOpen: false
    property bool overviewOpen: false
    property bool suppressSuperTap: false
    property bool codexOpen: false
    property bool tailscaleOpen: false
    property bool joplinOpen: false
    property bool clipboardOpen: false

    function closePopups() {
        powerOpen = false
        volumeOpen = false
        calendarOpen = false
        commandCenterOpen = false
        fullscreenLauncherOpen = false
        launcherOpen = false
        overviewOpen = false
        tailscaleOpen = false
        clipboardOpen = false
    }

    function toggleLauncher(open = !launcherOpen, fromSuperChord = false) {
        closePopups()
        codexOpen = false
        launcherOpen = open
        if (fromSuperChord) {
            suppressSuperTap = true
            superTapGuard.restart()
        }
    }

    function consumeSuperTap() {
        if (!suppressSuperTap)
            return false

        suppressSuperTap = false
        superTapGuard.stop()
        return true
    }

    function togglePower() {
        toggleCommandCenter()
    }

    function toggleVolume() {
        powerOpen = false
        calendarOpen = false
        commandCenterOpen = false
        volumeOpen = !volumeOpen
    }

    function toggleCalendar() {
        powerOpen = false
        volumeOpen = false
        commandCenterOpen = false
        calendarOpen = !calendarOpen
    }

    function toggleCommandCenter() {
        const opening = !commandCenterOpen
        closePopups()
        codexOpen = false
        commandCenterOpen = opening
    }

    function toggleCodex() {
        const opening = !codexOpen
        closePopups()
        codexOpen = opening
    }

    function toggleClipboard() {
        const opening = !clipboardOpen
        closePopups()
        codexOpen = false
        clipboardOpen = opening
    }

    function toggleJoplin() {
        const opening = !joplinOpen
        closePopups()
        codexOpen = false
        joplinOpen = opening
    }

    function toggleTailscale() {
        const opening = !tailscaleOpen
        closePopups()
        codexOpen = false
        tailscaleOpen = opening
    }

    Timer {
        id: superTapGuard

        interval: 5000
        repeat: false
        onTriggered: UiState.suppressSuperTap = false
    }

}
