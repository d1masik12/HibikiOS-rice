import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Flickable {
    id: lookTab
    contentHeight: col.implicitHeight
    clip: true

    component BlockCard: Rectangle {
        default property alias content: inner.data
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 24
        radius: HibikiState.cardRadius; color: HibikiState.cardColor; border.width: 1; border.color: HibikiState.uiTheme === "m3" ? Qt.alpha(HibikiState.accentColor, 0.22) : "#33ffffff"
        ColumnLayout { id: inner; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 } spacing: 10 }
    }

    component ChipBar: Row {
        id: cb
        property var opts: []
        property var vals: []
        property var cur
        signal picked(var v)
        spacing: 6
        Repeater {
            model: cb.opts.length
            delegate: Rectangle {
                required property int index
                property bool act: cb.vals[index] === cb.cur
                height: 28; width: t.implicitWidth + 20; radius: 10
                color: act ? (HibikiState.uiTheme === "m3" ? HibikiState.m3SecondaryContainer : Qt.alpha(HibikiState.accentColor, 0.26)) : (ma.containsMouse ? HibikiState.tileHoverColor : (HibikiState.uiTheme === "m3" ? HibikiState.m3ContainerHigh : "#16ffffff"))
                border.width: 1; border.color: act ? HibikiState.toggleAccent : (HibikiState.uiTheme === "m3" ? Qt.alpha(HibikiState.accentColor, 0.16) : "#33ffffff")
                Text { id: t; anchors.centerIn: parent; text: cb.opts[index]; color: act ? "#ffffff" : "#b8c8d8"; font.pixelSize: 12; font.bold: act }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cb.picked(cb.vals[index]) }
            }
        }
    }

    component TogglePill: Rectangle {
        id: tp
        property bool on: false
        signal switched(bool v)
        width: 48; height: 28; radius: 14
        color: on ? (HibikiState.uiTheme === "m3" ? HibikiState.m3PrimaryTone : Qt.alpha(HibikiState.accentColor, 0.34)) : (HibikiState.uiTheme === "m3" ? HibikiState.m3ContainerHigh : "#22ffffff")
        border.width: 1.5; border.color: on ? HibikiState.toggleAccent : (HibikiState.uiTheme === "m3" ? Qt.alpha(HibikiState.accentColor, 0.35) : "#44ffffff")
        Rectangle {
            width: (HibikiState.uiTheme === "m3" && tp.on) ? 20 : 16
            height: width; radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: tp.on ? parent.width - width - 4 : 5
            color: (HibikiState.uiTheme === "m3" && tp.on) ? "#18161b" : (tp.on ? HibikiState.toggleAccent : "#b8c7d9")
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on width { NumberAnimation { duration: 150 } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onPressed: tp.switched(!tp.on) }
    }

    ColumnLayout {
        id: col; width: parent.width; spacing: 12

                Text { text: "Стиль интерфейса (Дизайн-система)"; color: (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor) ? "#e6eef8" : HibikiState.accentColor; font.pixelSize: 13; font.bold: true }
        BlockCard {
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: [
                        { id: "ice",    title: "Ambient Ice",  sub: "Оригинал • Матовый лёд", bg: "#ad11161f", brd: "#aaffffff", rad: 16 },
                        { id: "m3",     title: "Material 3",   sub: "Тональный • Плотный",     bg: "#f4191d24", brd: "#33ffffff", rad: 12 },
                        { id: "liquid", title: "Liquid Glass", sub: "Капля • Преломление",     bg: "#44141c28", brd: "#ccffffff", rad: 22 }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        property bool active: HibikiState.uiTheme === modelData.id
                        Layout.fillWidth: true
                        height: 76
                        radius: modelData.rad
                        color: modelData.bg
                        border.width: active ? 2 : 1
                        border.color: active ? HibikiState.accentColor : modelData.brd
                        scale: tMa.pressed ? 0.95 : (active ? 1.03 : 1.0)
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                        Rectangle {
                            anchors.fill: parent; radius: parent.radius
                            visible: modelData.id !== "m3"
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: modelData.id === "liquid" ? "#55ffffff" : "#28ffffff" }
                                GradientStop { position: 0.5; color: "transparent" }
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 3
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.title
                                color: active ? HibikiState.accentColor : "#ffffff"
                                font.pixelSize: 13; font.bold: true
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.sub
                                color: "#a8bacd"
                                font.pixelSize: 10
                            }
                        }

                        MouseArea {
                            id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: HibikiState.setUiTheme(modelData.id)
                        }
                    }
                }
            }
        }

        Text {
            visible: HibikiState.uiTheme === "liquid"
            text: "Параметры Liquid Glass"
            color: (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor) ? "#e6eef8" : HibikiState.accentColor; font.pixelSize: 13; font.bold: true
        }
        BlockCard {
            visible: HibikiState.uiTheme === "liquid"
            RowLayout {
                Layout.fillWidth: true; spacing: 12
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Text { text: "Адаптировать цвет под палитру"; color: "#ffffff"; font.pixelSize: 13; font.bold: true }
                    Text { text: "Выкл — кристально прозрачное стекло с преломлением"; color: "#98a8b8"; font.pixelSize: 11 }
                }
                TogglePill {
                    on: HibikiState.liquidAdaptColor
                    onSwitched: (v) => { HibikiState.liquidAdaptColor = v; HibikiState.saveState() }
                }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: "#1cffffff" }
            RowLayout {
                Layout.fillWidth: true; spacing: 12
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Text { text: "Сила преломления и линзы"; color: "#ffffff"; font.pixelSize: 13; font.bold: true }
                    Text { text: "Искажение по краям капли и реакция на курсор"; color: "#98a8b8"; font.pixelSize: 11 }
                }
                Text { text: Math.round(HibikiState.liquidIntensity * 100) + "%"; color: HibikiState.accentColor; font.pixelSize: 12; font.bold: true }
            }
            Item {
                Layout.fillWidth: true; height: 24
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: "#26ffffff"
                    Rectangle { width: parent.width * Math.min(1.0, Math.max(0.0, (HibikiState.liquidIntensity - 0.2) / 1.8)); height: parent.height; radius: 3; color: HibikiState.accentColor }
                }
                Rectangle {
                    width: 18; height: 18; radius: 9; anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(parent.width - width, (parent.width - width) * ((HibikiState.liquidIntensity - 0.2) / 1.8)))
                    color: "#ffffff"; border.width: 2; border.color: HibikiState.accentColor
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    function upd(mx) { var r = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width))); HibikiState.liquidIntensity = Math.round((0.2 + r * 1.8) * 20) / 20; HibikiState.saveState() }
                    onPressed: (m) => upd(m.x)
                    onPositionChanged: (m) => { if (pressed) upd(m.x) }
                }
            }
        }

        Process {
            id: pickLockWallProc
            command: ["python3", "-c", "import subprocess; r = subprocess.run(['zenity', '--file-selection', '--file-filter=*.png *.jpg *.jpeg *.webp'], capture_output=True, text=True); print(r.stdout.strip())"]
            stdout: SplitParser { onRead: function(l) { if (l.trim() !== "") { HibikiState.lockWallpaper = l.trim(); HibikiState.saveState() } } }
        }

        Text { text: "Экран блокировки (Mod+Alt+L)"; color: HibikiState.accentColor; font.pixelSize: 13; font.bold: true }
        BlockCard {
            RowLayout {
                Layout.fillWidth: true; spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Text { text: "Обои локскрина (с размытием)"; color: "#ffffff"; font.pixelSize: 13; font.bold: true }
                    Text { text: (HibikiState.lockWallpaper || "") !== "" ? String(HibikiState.lockWallpaper).split("/").pop() : "Авто (текущие обои рабочего стола)"; color: "#98a8b8"; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                }
                Rectangle {
                    height: 28; width: pkL.implicitWidth + 16; radius: 9; color: Qt.alpha(HibikiState.accentColor, 0.22); border.width: 1; border.color: HibikiState.accentColor
                    Text { id: pkL; anchors.centerIn: parent; text: "Выбрать"; color: "#ffffff"; font.pixelSize: 11; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { pickLockWallProc.running = false; pickLockWallProc.running = true } }
                }
                Rectangle {
                    visible: (HibikiState.lockWallpaper || "") !== ""; height: 28; width: rstL.implicitWidth + 14; radius: 9; color: "#1cffffff"; border.width: 1; border.color: "#33ffffff"
                    Text { id: rstL; anchors.centerIn: parent; text: "Сброс"; color: "#d0deec"; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { HibikiState.lockWallpaper = ""; HibikiState.saveState() } }
                }
            }
        }

        Text { text: "Режим «Хамелеон»"; color: HibikiState.accentColor; font.pixelSize: 13; font.bold: true; Layout.topMargin: 4 }
        BlockCard {
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    spacing: 2
                    Text { text: "Синхронизация с обоями (awww)"; color: "#ffffff"; font.pixelSize: 13; font.bold: true }
                    Text { text: "Автоматически подбирает акцент под текущие обои"; color: "#90a4b8"; font.pixelSize: 11 }
                }
                Item { Layout.fillWidth: true }
                TogglePill {
                    on: HibikiState.paletteMode === "chameleon"
                    onSwitched: function(v) { if (v) HibikiState.enableChameleon(true); else HibikiState.selectPreset(HibikiState.presetId); }
                }
            }
        }

        Text { text: "Заготовки цветовых палитр"; color: HibikiState.accentColor; font.pixelSize: 13; font.bold: true; Layout.topMargin: 4 }
        BlockCard {
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Выбор пресета"; color: "#d6e2ee"; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                Row {
                    spacing: 10
                    Repeater {
                        model: HibikiState.palettePresets
                        delegate: Rectangle {
                            required property var modelData
                            property bool sel: HibikiState.paletteMode === "preset" && HibikiState.presetId === modelData.id
                            width: 30; height: 30; radius: 15
                            border.width: sel ? 2.5 : 1; border.color: sel ? "#ffffff" : "#55ffffff"
                            scale: sel ? 1.14 : 1.0
                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: modelData.c1 }
                                GradientStop { position: 1.0; color: modelData.c2 }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: HibikiState.selectPreset(modelData.id) }
                        }
                    }
                }
            }
        }

        Text { text: "Композитор Niri • Геометрия окон"; color: HibikiState.accentColor; font.pixelSize: 13; font.bold: true; Layout.topMargin: 4 }
        BlockCard {
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Отступы между окнами (Gaps)"; color: "#ffffff"; font.pixelSize: 13 }
                Item { Layout.fillWidth: true }
                ChipBar { opts: ["4 px", "8 px", "10 px", "14 px", "18 px"]; vals: [4, 8, 10, 14, 18]; cur: HibikiState.niriGaps; onPicked: function(v) { HibikiState.niriGaps = v; HibikiState.saveState(); HibikiState.applyNiriConfig() } }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Скругление углов окон"; color: "#d6e2ee"; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                ChipBar { opts: ["8 px", "12 px", "16 px", "22 px"]; vals: [8, 12, 16, 22]; cur: HibikiState.niriCornerRadius; onPicked: function(v) { HibikiState.niriCornerRadius = v; HibikiState.saveState(); HibikiState.applyNiriConfig() } }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Ледяная рамка активного окна"; color: "#d6e2ee"; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                ChipBar { opts: ["1 px", "2 px", "3 px", "4 px"]; vals: [1, 2, 3, 4]; cur: HibikiState.niriFocusWidth; onPicked: function(v) { HibikiState.niriFocusWidth = v; HibikiState.saveState(); HibikiState.applyNiriConfig() } }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Центрирование колонки"; color: "#d6e2ee"; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                ChipBar { opts: ["Никогда", "Всегда", "Если одно"]; vals: ["never", "always", "on-overflow"]; cur: HibikiState.niriCenterCol; onPicked: function(v) { HibikiState.niriCenterCol = v; HibikiState.saveState(); HibikiState.applyNiriConfig() } }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Мягкие тени под окнами"; color: "#d6e2ee"; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                TogglePill { on: HibikiState.niriShadow; onSwitched: function(v) { HibikiState.niriShadow = v; HibikiState.saveState(); HibikiState.applyNiriConfig() } }
            }
        }
    }
}
