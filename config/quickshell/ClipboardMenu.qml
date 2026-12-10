import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: root
    property var items: []
    property string error: ""
    property string query: ""
    readonly property var filtered: items.filter(item => item.preview.toLowerCase().includes(query.toLowerCase()))
    function choose(index) {
        if (!filtered[index] || selection.running) return
        selection.command = ["python3", Quickshell.shellDir + "/../hypr/scripts/clipboard-history.py", filtered[index].key]
        selection.running = true
    }
    onFilteredChanged: history.currentIndex = filtered.length ? 0 : -1
    IpcHandler { target: "clipboard"; function toggle(): void { UiState.toggleClipboard() } }
    Connections {
        target: UiState
        function onClipboardOpenChanged() {
            if (UiState.clipboardOpen) { loader.running = true; Qt.callLater(() => keyboard.forceActiveFocus()) }
            else { root.items = []; search.clear() }
        }
    }
    PanelWindow {
        visible: UiState.clipboardOpen
        screen: Hyprland.focusedMonitor ? Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor.name) : Quickshell.screens[0]
        anchors { top: true; right: true }
        margins { top: 32; right: 80 }
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true; focusable: true
        implicitWidth: 480; implicitHeight: 470; color: Theme.face
        FocusScope {
            id: keyboard
            anchors.fill: parent; focus: true
            Keys.onPressed: event => {
                event.accepted = true
                if (event.key === Qt.Key_Escape) UiState.clipboardOpen = false
                else if (event.key === Qt.Key_J || event.key === Qt.Key_Down) history.currentIndex = Math.min(root.filtered.length - 1, history.currentIndex + 1)
                else if (event.key === Qt.Key_K || event.key === Qt.Key_Up) history.currentIndex = Math.max(0, history.currentIndex - 1)
                else if (event.key === Qt.Key_Return) root.choose(history.currentIndex)
                else if (event.key === Qt.Key_Slash) search.forceActiveFocus()
                else event.accepted = false
            }
            Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.teal }
            ColumnLayout {
                anchors { fill: parent; margins: 10 }
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "CLIPBOARD"; color: Theme.teal; font.family: Theme.font; font.bold: true; Layout.fillWidth: true }
                    PlutoButton { text: "Refresh"; onClicked: loader.running = true }
                    PlutoButton { text: "X"; onClicked: UiState.clipboardOpen = false }
                }
                TextField {
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Search clipboard…"
                    color: Theme.ink; placeholderTextColor: Theme.light; selectionColor: Theme.selection; selectedTextColor: Theme.selectionText
                    font.family: Theme.font
                    background: Rectangle { color: Theme.inputBackground; border.color: search.activeFocus ? Theme.teal : Theme.shadow }
                    onTextChanged: root.query = text
                    onAccepted: keyboard.forceActiveFocus()
                    Keys.onEscapePressed: keyboard.forceActiveFocus()
                }
                Text { visible: root.error.length > 0 || !root.filtered.length; text: root.error || "Clipboard is empty"; color: Theme.warning; font.family: Theme.font }
                ListView {
                    id: history
                    Layout.fillWidth: true; Layout.fillHeight: true
                    clip: true; spacing: 4; model: root.filtered
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: history.width; height: 58
                        color: index === history.currentIndex ? Theme.selection : Theme.utility
                        border.color: index === history.currentIndex ? Theme.teal : Theme.shadow
                        Text {
                            anchors { fill: parent; margins: 7 }
                            text: modelData.preview; textFormat: Text.PlainText
                            color: Theme.ink; font.family: Theme.font; font.pixelSize: 12
                            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.choose(index) }
                    }
                }
                Text { text: "j/k select · Enter copy · / search · Esc close · paste with Ctrl+V"; color: Theme.light; font.family: Theme.font; font.pixelSize: 11 }
            }
        }
    }
    Process {
        id: loader
        command: ["python3", Quickshell.shellDir + "/../hypr/scripts/clipboard-history.py"]
        stdout: StdioCollector { onStreamFinished: {
            try { const data = JSON.parse(text); root.items = UiState.clipboardOpen ? data.items : []; root.error = data.error }
            catch (error) { root.error = "Clipboard unavailable" }
        } }
    }
    Process {
        id: selection
        stdout: StdioCollector { onStreamFinished: {
            try { const data = JSON.parse(text); if (data.ok) UiState.clipboardOpen = false; else root.error = data.error }
            catch (error) { root.error = "Could not copy item" }
        } }
    }
}
