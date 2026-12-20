import QtQuick

// Bar figure: icon and value in one colour (one colour per figure, as in the multicolor theme)
Item {
    id: stat

    property string icon
    property string value
    property color tint: Theme.fg
    property string tooltip // tooltip title, no tooltip when empty
    property string details
    property string hint
    property Component tooltipBody: null

    signal clicked
    signal rightClicked
    signal scrolled(int steps)

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: stat.icon
            color: stat.tint
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 3
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: stat.value !== ""
            text: stat.value
            color: stat.tint
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        onPressed: tip.dismiss()
        onClicked: mouse => mouse.button === Qt.RightButton ? stat.rightClicked() : stat.clicked()
        // Touchpads and high-resolution wheels send small deltas: one step per notch (120 units)
        property int wheelDelta: 0
        onWheel: wheel => {
            wheelDelta += wheel.angleDelta.y;
            const steps = Math.trunc(wheelDelta / 120);
            if (steps !== 0) {
                wheelDelta -= steps * 120;
                stat.scrolled(steps);
            }
        }
    }

    Tooltip {
        id: tip
        target: stat
        hovered: area.containsMouse
        title: stat.tooltip
        details: stat.details
        hint: stat.hint
        body: stat.tooltipBody
        tint: stat.tint
    }
}
