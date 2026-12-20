import QtQuick

// Key bindings cheat sheet for the keyboard tooltip: keys and descriptions, in two halves side by side
Row {
    id: sheet

    readonly property var rows: Keybinds.rows
    readonly property int half: Math.ceil(rows.length / 2)

    spacing: 36

    Repeater {
        model: 2

        delegate: Grid {
            id: column

            required property int index

            columns: 2
            columnSpacing: 16
            rowSpacing: 3

            Repeater {
                // Flattened [keys, description, keys, description, …] for the two-column grid
                model: sheet.rows.slice(column.index * sheet.half, (column.index + 1) * sheet.half).reduce((cells, row) => cells.concat([row.keys, row.description]), [])

                delegate: Text {
                    required property string modelData
                    required property int index

                    text: modelData
                    textFormat: Text.PlainText
                    color: index % 2 === 0 ? Theme.accent : Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }
            }
        }
    }
}
