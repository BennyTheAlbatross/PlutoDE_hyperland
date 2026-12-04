import QtQuick
import QtQuick.Controls.Basic

Button {
    id: root
    property color buttonColor: Theme.face
    property color textColor: Theme.dark
    property url iconSource: ""
    property int iconSize: 17
    implicitHeight: 24
    implicitWidth: Math.max(28, buttonContent.implicitWidth + 14)
    padding: 3
    hoverEnabled: true
    contentItem: Row {
        id: buttonContent
        spacing: root.iconSource.toString().length > 0 && root.text.length > 0 ? 5 : 0
        Image {
            width: root.iconSource.toString().length > 0 ? root.iconSize : 0
            height: root.iconSize
            visible: width > 0
            source: root.iconSource
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(root.iconSize, root.iconSize)
        }
        Text {
            text: root.text
            color: root.textColor
            font.family: Theme.font
            font.pixelSize: 12
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }
    background: Rectangle {
        color: root.down ? Qt.darker(root.buttonColor, 1.12) : root.buttonColor
        border.width: 1
        border.color: Theme.dark
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
            height: 1; color: root.down ? Theme.shadow : Theme.light
        }
        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 1 }
            width: 1; color: root.down ? Theme.shadow : Theme.light
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
            height: 1; color: root.down ? Theme.light : Theme.shadow
        }
        Rectangle {
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 1 }
            width: 1; color: root.down ? Theme.light : Theme.shadow
        }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
