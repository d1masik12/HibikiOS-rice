import ".."
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Rectangle {
    property string widgetTitle: "Погода"
    property string widgetDesc: "Температура, ощущаемая погода и ветер"
    property int defaultW: 250
    property bool hideBg: false
    property int defaultH: 120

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

    property string tempText: "--°"
    property string feelText: "Обновление..."
    property string windText: ""
    property string wIcon: "  "

    function pickIcon(code) {
        if (code === 0) return "  "
        if (code <= 3) return "  "
        if (code >= 45 && code <= 48) return "  "
        if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return "  "
        if ((code >= 71 && code <= 77) || (code >= 85 && code <= 86)) return "  "
        if (code >= 95) return "  "
        return "  "
    }

    Process {
        id: wProc
        command: ["curl", "-fsS", "https://open-meteo.com"]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                try {
                    var c = JSON.parse(line).current
                    tempText = Math.round(c.temperature_2m) + "°"
                    feelText = "Ощущается " + Math.round(c.apparent_temperature) + "°"
                    windText = "Ветер " + Math.round(c.wind_speed_10m) + " км/ч"
                    wIcon = pickIcon(c.weather_code)
                } catch (e) {}
            }
        }
    }
    Timer { interval: 1800000; running: true; repeat: true; onTriggered: { wProc.running = false; wProc.running = true } }

    RowLayout {
        anchors.fill: parent; anchors.margins: 16; spacing: 14
        Rectangle {
            width: 52; height: 52; radius: 16
            color: Qt.alpha(HibikiState.accentColor, 0.18)
            border.width: hideBg ? 0 : 1; border.color: Qt.alpha(HibikiState.accentColor, 0.35)
            Text { anchors.centerIn: parent; text: wIcon; font.family: "Symbols Nerd Font"; font.pixelSize: 28; color: HibikiState.accentColor }
        }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 2
            Text { text: tempText; color: "#ffffff"; font.pixelSize: 28; font.bold: true }
            Text { text: feelText; color: "#d4e2f0"; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
            Text { text: windText; color: "#98a8b8"; font.pixelSize: 11 }
        }
    }
}
