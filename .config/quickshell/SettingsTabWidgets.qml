import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root
    spacing: 12
    property var catalog: []
    property int subTab: 0

    function reloadCatalog() { scanProc.running = false; scanProc.running = true }
    Component.onCompleted: reloadCatalog()

    property var filteredCatalog: {
        var out = []
        var targetKind = root.subTab === 0 ? "builtin" : "custom"
        for (var i = 0; i < root.catalog.length; i++) {
            if (root.catalog[i].kind === targetKind) out.push(root.catalog[i])
        }
        return out
    }

    Process { id: scanProc; command: [Quickshell.env("HOME") + "/.config/quickshell/scan_widgets.py"]; stdout: SplitParser { onRead: function(l) { try { root.catalog = JSON.parse(l) } catch (e) {} } } }
    Process { id: importProc; command: ["python3", "-c", "import subprocess, shutil, pathlib; r = subprocess.run(['zenity', '--file-selection', '--file-filter=*.qml'], capture_output=True, text=True); f = r.stdout.strip(); f and shutil.copy(f, pathlib.Path.home() / '.config/quickshell/widgets/')"]; onExited: root.reloadCatalog() }
    Process { id: openDirProc; command: ["xdg-open", Quickshell.env("HOME") + "/.config/quickshell/widgets"] }
    Process { id: editFileProc }

    RowLayout {
        Layout.fillWidth: true; spacing: 8
        Repeater {
            model: [{ idx: 0, label: "Встроенные" }, { idx: 1, label: "Кастомные .qml" }]
            delegate: Rectangle {
                required property var modelData
                property bool active: root.subTab === modelData.idx
                height: 32; width: tLbl.implicitWidth + 24; radius: 11
                color: active ? (HibikiState.uiTheme === "m3" ? HibikiState.m3SecondaryContainer : Qt.alpha(HibikiState.accentColor, 0.28)) : (tMa.containsMouse ? "#24ffffff" : "#14ffffff")
                border.width: 1; border.color: active ? HibikiState.accentColor : "#28ffffff"
                Text { id: tLbl; anchors.centerIn: parent; text: modelData.label; color: active ? "#ffffff" : "#b8c8d8"; font.pixelSize: 12; font.bold: active }
                MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.subTab = modelData.idx }
            }
        }
        Item { Layout.fillWidth: true }
        Rectangle {
            visible: root.subTab === 1; height: 30; width: impL.implicitWidth + 16; radius: 10
            color: Qt.alpha(HibikiState.accentColor, 0.22); border.width: 1; border.color: HibikiState.accentColor
            Text { id: impL; anchors.centerIn: parent; text: "+ Подгрузить .qml"; color: "#ffffff"; font.pixelSize: 11; font.bold: true }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { importProc.running = false; importProc.running = true } }
        }
        Rectangle {
            visible: root.subTab === 1; height: 30; width: dirL.implicitWidth + 14; radius: 10
            color: "#18ffffff"; border.width: 1; border.color: "#33ffffff"
            Text { id: dirL; anchors.centerIn: parent; text: "Папка"; color: "#d0deec"; font.pixelSize: 11 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { openDirProc.running = false; openDirProc.running = true } }
        }
    }

    Text { visible: HibikiState.desktopWidgets.length > 0; text: "Активные на рабочем столе"; color: HibikiState.accentColor; font.pixelSize: 13; font.bold: true }
    Repeater {
        model: HibikiState.desktopWidgets
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true; height: 46; radius: 14; color: HibikiState.cardColor; border.width: 1; border.color: modelData.enabled ? HibikiState.accentColor : "#26ffffff"
            MouseArea { z: -1; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: HibikiState.openWidgetEditor({ id: modelData.id, title: modelData.title, source: modelData.source, defaultW: modelData.w, defaultH: modelData.h }) }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10; spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 1
                    Text { text: modelData.title; color: "#ffffff"; font.pixelSize: 13; font.bold: true }
                    Text { text: modelData.screen + " • X:" + modelData.x + " Y:" + modelData.y; color: "#98a8b8"; font.pixelSize: 11 }
                }
                                Rectangle {
                    z: 5; height: 26; width: edPosL.implicitWidth + 14; radius: 8
                    color: Qt.alpha(HibikiState.accentColor, 0.22); border.width: 1; border.color: HibikiState.accentColor
                    Text { id: edPosL; anchors.centerIn: parent; text: "Edit"; color: "#ffffff"; font.pixelSize: 11; font.bold: true }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: HibikiState.openWidgetEditor({ id: modelData.id, title: modelData.title, source: modelData.source, defaultW: modelData.w, defaultH: modelData.h })
                    }
                }
Rectangle {
                    z: 5; width: 26; height: 26; radius: 8; color: "#1cffffff"; border.width: 1; border.color: "#33ffffff"
                    Text { anchors.centerIn: parent; text: "✎"; color: "#d8e6f3"; font.pixelSize: 13 }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            editFileProc.command = ["python3", "-c", "import shutil, subprocess, sys; f = sys.argv[1]; ed = next((c for c in ['code', 'zed', 'kate', 'mousepad', 'geany'] if shutil.which(c)), None); term = next((t for t in ['kitty', 'foot', 'alacritty', 'wezterm'] if shutil.which(t)), None); sh_ed = next((e for e in ['nvim', 'vim', 'nano'] if shutil.which(e)), 'vi'); subprocess.Popen([ed, f] if ed else ([term, '-e', sh_ed, f] if term else ['xdg-open', f]))", modelData.source]
                            editFileProc.running = false; editFileProc.running = true
                        }
                    }
                }
                Rectangle {
                    width: 38; height: 22; radius: 11; color: modelData.enabled ? HibikiState.toggleAccent : "#26ffffff"
                    Rectangle { width: 16; height: 16; radius: 8; y: 3; x: modelData.enabled ? parent.width - width - 3 : 3; color: modelData.enabled ? "#11161f" : "#b8c8d8" }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: HibikiState.toggleDesktopWidget(modelData.id, !modelData.enabled) }
                }
                Rectangle {
                    width: 26; height: 26; radius: 8; color: "#22ff6b6b"
                    Text { anchors.centerIn: parent; text: "✕"; color: "#ff8787"; font.pixelSize: 12; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: HibikiState.removeDesktopWidget(modelData.id) }
                }
            }
        }
    }

    // Пустое состояние для кастомной вкладки: No widgets + путь до папки
    Rectangle {
        visible: root.subTab === 1 && root.filteredCatalog.length === 0
        Layout.fillWidth: true
        height: 150
        radius: 16
        color: HibikiState.cardColor
        border.width: 1
        border.color: "#28ffffff"

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6
            Text { Layout.alignment: Qt.AlignHCenter; text: "  "; font.family: "Symbols Nerd Font"; font.pixelSize: 28; color: HibikiState.accentColor }
            Text { Layout.alignment: Qt.AlignHCenter; text: "No widgets"; color: "#ffffff"; font.pixelSize: 15; font.bold: true }
            Text { Layout.alignment: Qt.AlignHCenter; text: "~/.config/quickshell/widgets/"; color: "#98a8b8"; font.pixelSize: 12 }
        }
    }

    Repeater {
        model: root.filteredCatalog
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true; height: 54; radius: 14; color: HibikiState.cardColor; border.width: 1; border.color: "#26ffffff"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Text { text: modelData.title; color: "#ffffff"; font.pixelSize: 13; font.bold: true }
                    Text { text: modelData.desc; color: "#98a8b8"; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                }
                Rectangle {
                    visible: modelData.kind === "custom"
                    height: 26; width: cEdL.implicitWidth + 14; radius: 8
                    color: "#1cffffff"; border.width: 1; border.color: "#33ffffff"
                    Text { id: cEdL; anchors.centerIn: parent; text: "✎ Редактировать"; color: "#d8e6f3"; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { editFileProc.command = ["xdg-open", modelData.source]; editFileProc.running = false; editFileProc.running = true } }
                }
                Text { text: "Разместить →"; color: HibikiState.accentColor; font.pixelSize: 12; font.bold: true }
            }
            MouseArea { z: -1; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: HibikiState.openWidgetEditor(modelData) }
        }
    }
}
