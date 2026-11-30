import ".."
import QtQuick
import QtQuick.Layouts

Rectangle {
    property string widgetTitle: "Крупные часы"
    property string widgetDesc: "Минималистичные часы, день недели и дата"
    property int defaultW: 260
    property bool hideBg: false
    property int defaultH: 130

    radius: HibikiState.panelRadius
    color: hideBg ? "transparent" : (HibikiState.uiTheme === "m3" ? HibikiState.m3Surface : HibikiState.glassColor)
    border.width: hideBg ? 0 : 1
    border.color: HibikiState.uiTheme === "m3" ? Qt.alpha(HibikiState.accentColor, 0.28) : "#55ffffff"
    clip: true

    Rectangle {
        anchors.fill: parent; radius: parent.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: hideBg ? "transparent" : HibikiState.specularTop }
            GradientStop { position: 0.45; color: "#00000000" }
        }
    }

    property string hhStr: Qt.formatTime(new Date(), "HH")
    property string mmStr: Qt.formatTime(new Date(), "mm")
    property string ssStr: Qt.formatTime(new Date(), "ss")
    property string dateStr: Qt.formatDate(new Date(), "ddd, d MMM")

    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            var d = new Date()
            parent.hhStr = Qt.formatTime(d, "HH")
            parent.mmStr = Qt.formatTime(d, "mm")
            parent.ssStr = Qt.formatTime(d, "ss")
            parent.dateStr = Qt.formatDate(d, "ddd, d MMM")
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 4
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4
            Text { text: hhStr; color: "#ffffff"; font.pixelSize: 44; font.bold: true }
            Text { text: ":"; color: HibikiState.accentColor; font.pixelSize: 38; font.bold: true }
            Text { text: mmStr; color: Qt.lighter(HibikiState.accentColor, 1.25); font.pixelSize: 44; font.bold: true }
            Text { text: ssStr; color: "#98a8b8"; font.pixelSize: 15; font.bold: true; Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 8 }
        }
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            height: 22; width: dLbl.implicitWidth + 18; radius: 11
            color: Qt.alpha(HibikiState.accentColor, 0.16)
            Text { id: dLbl; anchors.centerIn: parent; text: dateStr; color: "#d8e6f3"; font.pixelSize: 11; font.bold: true }
        }
    }
}
