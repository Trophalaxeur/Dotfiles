import QtQuick

// One bar island: a rounded box sized to its row of items
Rectangle {
    default property alias content: row.data
    property alias spacing: row.spacing

    implicitWidth: row.implicitWidth + 24
    color: Theme.bgAlt
    radius: Theme.radius

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 14
    }
}
