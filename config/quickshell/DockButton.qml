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
        background: Rectangle { color: Theme.teal; border.width: 1; border.color: Theme.dark }
    }

    background: Rectangle {
        color: root.down ? Qt.darker(Theme.face, 1.12) : Theme.face
        border.width: 1
        border.color: Theme.dark
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
            height: 2
            color: root.down ? Theme.shadow : Theme.light
        }
        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 1 }
            width: 2
            color: root.down ? Theme.shadow : Theme.light
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
            height: 2
            color: root.down ? Theme.light : Theme.shadow
        }
        Rectangle {
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 1 }
            width: 2
            color: root.down ? Theme.light : Theme.shadow
        }
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
