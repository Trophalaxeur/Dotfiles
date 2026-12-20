import Quickshell
import QtQuick

// Hover tooltip below a bar item, shown after a short delay: a title, detail lines, an optional
// custom body and a dimmed hint about clicks. The popup window only exists while it is shown.
Scope {
    id: root

    required property Item target
    property bool hovered: false
    property string title
    property string details
    property string hint
    property Component body: null // extra content under the details
    property color tint: Theme.accent

    property bool shown: false

    // Hide on click: the click usually opens a panel the tooltip would cover
    function dismiss(): void {
        delay.stop();
        shown = false;
    }

    onHoveredChanged: {
        dismiss();
        if (hovered)
            delay.start();
    }

    Timer {
        id: delay
        interval: 400
        onTriggered: root.shown = true
    }

    LazyLoader {
        active: root.shown && root.title !== ""

        PopupWindow {
            // Items are centred in the bar: stretch the anchor rect down to the bar's bottom edge
            readonly property real belowItem: root.target.Window.height - root.target.mapToItem(null, 0, root.target.height).y

            anchor.item: root.target
            anchor.rect.width: root.target.width
            anchor.rect.height: root.target.height + belowItem + 6
            anchor.edges: Edges.Bottom
            anchor.gravity: Edges.Bottom
            anchor.adjustment: PopupAdjustment.SlideX
            visible: true
            color: "transparent"
            implicitWidth: box.implicitWidth
            implicitHeight: box.implicitHeight

            Rectangle {
                id: box

                implicitWidth: content.implicitWidth + 24
                implicitHeight: content.implicitHeight + 16
                color: Theme.bg
                radius: 8
                border.width: 1
                border.color: Qt.alpha(root.tint, 0.6)

                Column {
                    id: content

                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: root.title
                        textFormat: Text.PlainText
                        color: root.tint
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                    }

                    Text {
                        visible: root.details !== ""
                        text: root.details
                        textFormat: Text.PlainText
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }

                    Loader {
                        active: root.body !== null
                        sourceComponent: root.body
                    }

                    Text {
                        visible: root.hint !== ""
                        text: root.hint
                        textFormat: Text.PlainText
                        color: Theme.grey
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }
        }
    }
}
