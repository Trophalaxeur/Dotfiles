import QtQuick

// Horizontal slider with a leading glyph; emits moved(value) while clicked or dragged (0..1)
Item {
    id: slider

    property real value: 0
    property string icon
    property color tint: Theme.accent

    signal moved(real value)

    implicitHeight: 28

    Text {
        id: glyph
        anchors.verticalCenter: parent.verticalCenter
        text: slider.icon
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: 18
    }

    Rectangle {
        id: track

        anchors {
            left: glyph.right
            leftMargin: 12
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        height: 8
        radius: 4
        color: Theme.bgHighlight

        Rectangle {
            width: track.width * Math.max(0, Math.min(1, slider.value))
            height: parent.height
            radius: 4
            color: slider.tint
        }

        MouseArea {
            function apply(x) {
                slider.moved(Math.max(0, Math.min(1, x / track.width)));
            }

            anchors.fill: parent
            anchors.topMargin: -10
            anchors.bottomMargin: -10
            onPressed: mouse => apply(mouse.x)
            onPositionChanged: mouse => {
                if (pressed)
                    apply(mouse.x);
            }
        }
    }
}
