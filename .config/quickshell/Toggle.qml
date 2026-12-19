import QtQuick

// Quick settings tile: accent background when on
Rectangle {
    id: tile

    property string icon
    property string label
    property string detail
    property bool checked

    signal toggled

    implicitHeight: 68
    radius: Theme.radius
    color: checked ? Theme.accent : Theme.bgHighlight
    opacity: enabled ? 1 : 0.5

    Column {
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            margins: 12
        }
        spacing: 2

        Text {
            text: tile.icon
            color: tile.checked ? Theme.bg : Theme.fg
            font.family: Theme.font
            font.pixelSize: 18
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: tile.label
            color: tile.checked ? Theme.bg : Theme.fg
            font.family: Theme.font
            font.pixelSize: 12
            font.bold: true
        }

        Text {
            width: parent.width
            visible: tile.detail !== ""
            elide: Text.ElideRight
            text: tile.detail
            color: tile.checked ? Theme.bg : Theme.grey
            font.family: Theme.font
            font.pixelSize: 11
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: tile.enabled
        onClicked: tile.toggled()
    }
}
