import QtQuick

// Circular gauge (0..1) with a centred label
Item {
    id: ring

    property real value: 0
    property color tint: Theme.accent
    property string label

    implicitWidth: 64
    implicitHeight: 64
    onValueChanged: canvas.requestPaint()

    Canvas {
        id: canvas

        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            const r = width / 2 - 4;
            const end = -Math.PI / 2 + 2 * Math.PI * Math.max(0, Math.min(1, ring.value));
            ctx.reset();
            ctx.lineWidth = 6;
            ctx.lineCap = "round";
            ctx.strokeStyle = Theme.bgHighlight.toString();
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, r, 0, 2 * Math.PI);
            ctx.stroke();
            ctx.strokeStyle = ring.tint.toString();
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, r, -Math.PI / 2, end);
            ctx.stroke();
        }
    }

    Text {
        anchors.centerIn: parent
        text: ring.label
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: 11
    }
}
