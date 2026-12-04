import QtQuick
Rectangle {
    color: Theme.face
    border.color: Theme.teal
    border.width: 2
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 3 }
        height: 1; color: Theme.light
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 3 }
        height: 1; color: Theme.shadow
    }
}
