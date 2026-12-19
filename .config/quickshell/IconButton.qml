import QtQuick

// Clickable glyph
Text {
    id: button

    property color idleColor: Theme.fg
    property color hoverColor: Theme.accent

    signal clicked

    color: area.containsMouse ? hoverColor : idleColor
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
