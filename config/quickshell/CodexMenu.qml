import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    IpcHandler { target: "codex"; function toggle(): void { UiState.toggleCodex() } }
    PanelWindow {
        id: popup
        visible: UiState.codexOpen
        screen: Hyprland.focusedMonitor ? Quickshell.screens.find(item => item.name === Hyprland.focusedMonitor.name) : Quickshell.screens[0]
        anchors { top: true; right: true }
        margins { top: 32; right: 38 }
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true; focusable: true
        implicitWidth: 370; implicitHeight: 350; color: Theme.face
        Rectangle {
            anchors.fill: parent; anchors.margins: 2; color: Theme.face; border.width: 2; border.color: Theme.shadow
            ColumnLayout {
                anchors { fill: parent; margins: 8 }
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 38; color: Theme.selection
                    RowLayout { anchors { fill: parent; margins: 5 }
                        Image { source: Qt.resolvedUrl("icons/codex.svg"); sourceSize: Qt.size(22,22) }
                        Text { Layout.fillWidth: true; text: "CODEX / CHATGPT"; color: Theme.light; font.family: Theme.font; font.bold: true }
                        PlutoButton { text: "X"; onClicked: UiState.codexOpen = false }
                    }
                }
                Text { text: usage.plan ? usage.plan.toUpperCase() + " PLAN" : usage.status; color: Theme.ink; font.family: Theme.font; font.bold: true }
                Text { text: usage.primary >= 0 ? "Session window used: " + Math.round(usage.primary) + "%" : "Session window: unavailable"; color: Theme.ink; font.family: Theme.font }
                ProgressBar { Layout.fillWidth: true; from: 0; to: 100; value: Math.max(0, usage.primary) }
                Text { text: usage.secondary >= 0 ? "Weekly window used: " + Math.round(usage.secondary) + "%" : "Weekly window: unavailable"; color: Theme.ink; font.family: Theme.font }
                ProgressBar { Layout.fillWidth: true; from: 0; to: 100; value: Math.max(0, usage.secondary) }
                Text { text: "Local tokens this month: " + Number(usage.monthTokens).toLocaleString(Qt.locale(), "f", 0); color: Theme.teal; font.family: Theme.font; font.bold: true }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.shadow }
                TextField { id: prompt; Layout.fillWidth: true; placeholderText: "Ask Codex to work on something…"; font.family: Theme.font; onAccepted: send.clicked() }
                RowLayout {
                    Layout.fillWidth: true
                    PlutoButton { id: send; Layout.fillWidth: true; text: "Send to Codex"; enabled: prompt.text.trim().length > 0; onClicked: { Quickshell.execDetached(["alacritty", "-e", Quickshell.shellDir + "/../hypr/scripts/codex-prompt.sh", prompt.text]); prompt.clear() } }
                    PlutoButton { text: "New terminal"; onClicked: Quickshell.execDetached(["alacritty", "-e", "codex"]) }
                    PlutoButton { text: "Open ChatGPT"; buttonColor: Theme.selection; textColor: Theme.light; onClicked: Quickshell.execDetached(["chatgpt"]) }
                    PlutoButton { text: "↻"; onClicked: usage.running = true }
                }
            }
        }
    }
    Process {
        id: usage
        property string plan: ""; property real primary: -1; property real secondary: -1; property real monthTokens: 0; property string status: "Loading…"
        command: [Quickshell.shellDir + "/../hypr/scripts/codex-usage.py"]
        stdout: StdioCollector { onStreamFinished: { try { const data = JSON.parse(text); usage.plan=data.plan; usage.primary=data.primary; usage.secondary=data.secondary; usage.monthTokens=data.monthTokens; usage.status=data.status } catch(error) { usage.status="Usage unavailable" } } }
    }
    Timer { interval: 900000; repeat: true; running: true; triggeredOnStart: true; onTriggered: usage.running = true }
}
