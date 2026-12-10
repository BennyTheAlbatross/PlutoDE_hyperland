import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

Scope {
    PanelWindow {
        id: popup
        visible: UiState.calendarOpen
        screen: Hyprland.focusedMonitor ? Quickshell.screens.find(item => item.name === Hyprland.focusedMonitor.name) : Quickshell.screens[0]
        anchors { top: true; left: true }
        margins { top: 32; left: Math.max(0, (popup.screen.width - popup.implicitWidth) / 2) }
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true
        focusable: true
        implicitWidth: 330
        implicitHeight: 322
        color: Theme.face

        property int shownYear: clock.date.getFullYear()
        property int shownMonth: clock.date.getMonth()
        readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

        function daysForMonth() {
            const start = (new Date(shownYear, shownMonth, 1).getDay() + 6) % 7
            const count = new Date(shownYear, shownMonth + 1, 0).getDate()
            const cells = []
            for (let index = 0; index < 42; ++index) {
                const day = index - start + 1
                cells.push(day >= 1 && day <= count ? day : 0)
            }
            return cells
        }

        function moveMonth(delta) {
            const next = new Date(shownYear, shownMonth + delta, 1)
            shownYear = next.getFullYear()
            shownMonth = next.getMonth()
        }

        Rectangle {
            anchors.fill: parent; anchors.margins: 2
            color: Theme.face; border.width: 2; border.color: Theme.shadow
            ColumnLayout {
                anchors { fill: parent; margins: 7 }
                spacing: 5
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 48; color: Theme.selection
                    Column {
                        anchors.centerIn: parent
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, "HH:mm:ss"); color: Theme.light; font.family: Theme.font; font.pixelSize: 20; font.bold: true }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, "dddd, dd MMMM yyyy"); color: Theme.light; font.family: Theme.font; font.pixelSize: 11 }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    PlutoButton { text: "◀"; onClicked: popup.moveMonth(-1) }
                    Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: popup.monthNames[popup.shownMonth] + " " + popup.shownYear; font.family: Theme.font; font.bold: true; color: Theme.ink }
                    PlutoButton { text: "▶"; onClicked: popup.moveMonth(1) }
                }
                GridLayout {
                    Layout.fillWidth: true; columns: 7; rowSpacing: 2; columnSpacing: 2
                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                        Text { required property string modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.teal; font.family: Theme.font; font.bold: true; font.pixelSize: 11 }
                    }
                    Repeater {
                        model: popup.daysForMonth()
                        Rectangle {
                            required property int modelData
                            Layout.fillWidth: true; implicitHeight: 25
                            readonly property bool today: modelData > 0 && modelData === clock.date.getDate() && popup.shownMonth === clock.date.getMonth() && popup.shownYear === clock.date.getFullYear()
                            color: today ? Theme.selection : Theme.face
                            border.width: modelData > 0 ? 1 : 0
                            border.color: today ? Theme.dark : Theme.shadow
                            Text { anchors.centerIn: parent; text: modelData > 0 ? modelData : ""; color: parent.today ? Theme.ink : Theme.ink; font.family: Theme.font; font.pixelSize: 11 }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    PlutoButton { text: "Today"; onClicked: { popup.shownYear = clock.date.getFullYear(); popup.shownMonth = clock.date.getMonth() } }
                    Item { Layout.fillWidth: true }
                    PlutoButton { text: "X"; onClicked: UiState.calendarOpen = false }
                }
            }
        }
        SystemClock { id: clock; precision: SystemClock.Seconds }
    }
}

