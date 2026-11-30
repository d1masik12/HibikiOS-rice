import ".."
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Rectangle {
    property string widgetTitle: "Быстрые заметки"
    property string widgetDesc: "Мини-блокнот на рабочем столе"
    property int defaultW: 280
    property bool hideBg: false
    property int defaultH: 160

    radius: HibikiState.panelRadius
    color: hideBg ? "transparent" : (HibikiState.uiTheme === "m3" ? HibikiState.m3Surface : HibikiState.glassColor)
    border.width: hideBg ? 0 : 1
    border.color: HibikiState.uiTheme === "m3" ? Qt.alpha(HibikiState.accentColor, 0.28) : "#55ffffff"
    clip: true

    Rectangle {
        anchors.fill: parent; radius: parent.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: hideBg ? "transparent" : HibikiState.specularTop }
            GradientStop { position: 0.35; color: "#00000000" }
        }
    }

    property string noteFile: Quickshell.env("HOME") + "/.cache/hibiki-notes.txt"
    Process { command: ["cat", noteFile]; running: true; stdout: StdioCollector { onStreamFinished: if (text.length > 0) edit.text = text } }
    Process { id: sv }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 14; spacing: 8
        RowLayout {
            spacing: 6
            Text { text: "  "; font.family: "Symbols Nerd Font"; font.pixelSize: 14; color: HibikiState.accentColor }
            Text { text: "Заметки"; color: "#ffffff"; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: "#1cffffff" }
        Flickable {
            Layout.fillWidth: true; Layout.fillHeight: true; contentWidth: width; contentHeight: edit.implicitHeight; clip: true
            TextEdit {
                id: edit; width: parent.width; text: "Кликни, чтобы записать..."
                color: "#e2eef8"; font.pixelSize: 12; wrapMode: TextEdit.Wrap
                onTextChanged: tmr.restart()
            }
        }
    }
    Timer {
        id: tmr; interval: 600
        onTriggered: { sv.command = ["python3", "-c", "import pathlib,sys; pathlib.Path(sys.argv).write_text(sys.argv)", noteFile, edit.text]; sv.running = false; sv.running = true }
    }
}
