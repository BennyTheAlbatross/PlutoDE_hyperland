pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool powerOpen: false
    property bool volumeOpen: false
    property bool calendarOpen: false
    property bool commandCenterOpen: false
    property bool codexOpen: false
    property bool tailscaleOpen: false

    function closePopups() {
        powerOpen = false
        volumeOpen = false
        calendarOpen = false
        commandCenterOpen = false
        tailscaleOpen = false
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

    function toggleTailscale() {
        const opening = !tailscaleOpen
        closePopups()
        codexOpen = false
        tailscaleOpen = opening
    }

}
