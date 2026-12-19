import QtQuick

// Clickable glyph
Text {
    id: button

    signal clicked

    color: area.containsMouse ? Theme.accent : Theme.fg
    font.family: Theme.font
    font.pixelSize: 20

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        onClicked: button.clicked()
    }
}
