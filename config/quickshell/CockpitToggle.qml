import QtQuick
import QtQuick.Controls.Basic
CheckBox {
    id: toggle
    padding: 2
    spacing: 8
    indicator: Rectangle {
        x: toggle.leftPadding
        y: (toggle.height - height) / 2
        width: 16; height: 16
        color: toggle.checked ? Theme.selection : Theme.background
        border.color: Theme.shadow; border.width: 1
        Text { anchors.centerIn: parent; text: toggle.checked ? "✓" : ""; color: Theme.selectionText; font.bold: true; font.pixelSize: 14 }
    }
    contentItem: CockpitLabel {
        text: toggle.text
        leftPadding: 24
        verticalAlignment: Text.AlignVCenter
    }
}
