import QtQuick
import QtQuick.Controls.Basic

Button {
    id: root
    property color buttonColor: Theme.face
    property color textColor: buttonColor === Theme.selection ? Theme.selectionText : Theme.ink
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
        color: root.down ? Theme.selection : root.hovered ? Theme.utility : root.buttonColor
        radius: 3
        border.width: 1
        border.color: root.activeFocus || root.hovered ? Theme.teal : Theme.shadow
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
