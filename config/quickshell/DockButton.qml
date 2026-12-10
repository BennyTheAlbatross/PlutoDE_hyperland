import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

Button {
    id: root
    required property url iconSource
    required property string label
    Layout.preferredWidth: 48
    Layout.fillHeight: true
    padding: 3
    hoverEnabled: true
    Accessible.name: label

    contentItem: Image {
        source: root.iconSource
        sourceSize: Qt.size(36, 36)
        fillMode: Image.PreserveAspectFit
    }

    ToolTip {
        visible: root.hovered
        text: root.label
        delay: 450
        parent: root
        y: -implicitHeight - 6
        x: Math.round((root.width - implicitWidth) / 2)
        contentItem: Text { text: root.label; color: Theme.light; font.family: Theme.font; font.pixelSize: 11 }
        background: Rectangle { color: Theme.face; border.width: 1; border.color: Theme.shadow }
    }

    background: Rectangle {
        color: root.down ? Theme.selection : root.hovered ? Theme.utility : Theme.face
        radius: 3
        border.width: 1
        border.color: root.activeFocus || root.hovered ? Theme.teal : Theme.shadow
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
