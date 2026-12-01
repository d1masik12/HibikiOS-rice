import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Scope {
    id: root
    property string query: ""
    property int virtualIndex: 0
    readonly property int selectedIndex: filteredApps.length > 0 ? ((virtualIndex % filteredApps.length) + filteredApps.length) % filteredApps.length : 0
    property real visualIndex: virtualIndex
    property real wheelAccum: 0.0
    property bool launchingPulse: false
    Behavior on visualIndex { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    function stepSelection(delta) {
        if (filteredApps.length <= 0) return
        virtualIndex += delta
    }

    function jumpToIndex(targetIdx) {
        var n = filteredApps.length
        if (n <= 0) return
        var cur = ((virtualIndex % n) + n) % n
        var diff = targetIdx - cur
        if (diff > n / 2) diff -= n
        else if (diff < -n / 2) diff += n
        virtualIndex += diff
    }

    readonly property bool isCalc: query.trim().startsWith("=")
    readonly property bool isCmd: query.trim().startsWith(">")
    readonly property string calcResult: {
        if (!isCalc) return ""
        var expr = query.trim().slice(1).trim()
        if (expr === "") return "..."
        if (!/^[0-9+\-*/().\s%^]+$/.test(expr)) return "Ошибка выражения"
        try {
            var val = Function("return (" + expr.replace(/\^/g, "**") + ")")()
            return (typeof val === "number" && isFinite(val)) ? String(Math.round(val * 1000000) / 1000000) : "..."
        } catch (e) { return "..." }
    }

    property var filteredApps: {
        if (isCalc || isCmd) return []
        var all = DesktopEntries.applications.values
        var q = root.query.trim().toLowerCase()
        var res = []
        for (var i = 0; i < all.length; i++) {
            var a = all[i]
            if (!a || a.noDisplay) continue
            var n = (a.name || "").toLowerCase()
            var g = (a.genericName || "").toLowerCase()
            var c = (a.comment || "").toLowerCase()
            if (q === "" || n.indexOf(q) !== -1 || g.indexOf(q) !== -1 || c.indexOf(q) !== -1) res.push(a)
        }
        res.sort(function(a, b) {
            if (q !== "") {
                var as = (a.name || "").toLowerCase().startsWith(q) ? 0 : 1
                var bs = (b.name || "").toLowerCase().startsWith(q) ? 0 : 1
                if (as !== bs) return as - bs
            }
            return (a.name || "").localeCompare(b.name || "")
        })
        return res
    }

    function launchCurrent() {
        if (isCalc) {
            if (calcResult !== "" && calcResult !== "..." && calcResult !== "Ошибка выражения") {
                execProc.command = ["wl-copy", calcResult]; execProc.running = false; execProc.running = true
                HibikiState.launcherOpen = false
            }
            return
        }
        if (isCmd) {
            var cmd = query.trim().slice(1).trim()
            if (cmd !== "") {
                execProc.command = ["sh", "-c", cmd]; execProc.running = false; execProc.running = true
                HibikiState.launcherOpen = false
            }
            return
        }
        if (filteredApps.length > 0) {
            var app = filteredApps[Math.max(0, Math.min(filteredApps.length - 1, selectedIndex))]
            root.launchingPulse = true
            if (app) app.execute()
            launchCloseTimer.restart()
        }
    }

    Timer {
        id: launchCloseTimer
        interval: 150
        onTriggered: { root.launchingPulse = false; HibikiState.launcherOpen = false }
    }
    Process { id: execProc }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            HibikiState.controlOpen = false; HibikiState.notifOpen = false; HibikiState.settingsOpen = false; HibikiState.activePopover = ""
            if (!HibikiState.launcherOpen) { root.query = ""; root.virtualIndex = 0 }
            HibikiState.launcherOpen = !HibikiState.launcherOpen
        }
        function open(): void {
            HibikiState.controlOpen = false; HibikiState.notifOpen = false; HibikiState.settingsOpen = false; HibikiState.activePopover = ""
            root.query = ""; root.virtualIndex = 0; HibikiState.launcherOpen = true
        }
        function close(): void { HibikiState.launcherOpen = false }
    }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: lWin
            required property var modelData
            screen: modelData
            property string scrName: screen ? screen.name : "DP-1"
            property bool isTarget: scrName === HibikiState.activeOutput
            property bool wantOpen: HibikiState.launcherOpen && isTarget
            property real openAnim: wantOpen ? 1.0 : 0.0
            Behavior on openAnim { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            visible: openAnim > 0.01
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: wantOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            property color accentCol: (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor) ? "#ffffff" : HibikiState.accentColor

            onWantOpenChanged: {
                if (wantOpen) {
                    HibikiState.captureScreen(scrName)
                    searchInp.forceActiveFocus()
                }
            }

            Rectangle {
                anchors.fill: parent; color: "#78070a10"
                opacity: lWin.openAnim
                MouseArea {
                    anchors.fill: parent
                    onClicked: HibikiState.launcherOpen = false
                    onWheel: (ev) => {
                        root.wheelAccum += (ev.angleDelta.y !== 0 ? ev.angleDelta.y : ev.angleDelta.x)
                        if (root.wheelAccum <= -90) { root.stepSelection(1); root.wheelAccum = 0 }
                        else if (root.wheelAccum >= 90) { root.stepSelection(-1); root.wheelAccum = 0 }
                    }
                }
            }

            Item {
                id: launcherStage
                anchors.fill: parent
                transformOrigin: Item.Center
                scale: 0.78 + 0.22 * lWin.openAnim
                opacity: Math.min(1.0, lWin.openAnim * 1.25)

            Rectangle {
                id: searchPill
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(parent.height * 0.22) }
                width: 540; height: 56; radius: HibikiState.uiTheme === "m3" ? 18 : 28
                color: "transparent"; border.width: 1.5; border.color: lWin.accentCol; clip: true
                IceShaderLayer { cornerRadius: parent.radius; intensity: 0.95; topBarOffset: 0; screenName: lWin.scrName; screenPos: Qt.point(searchPill.x, searchPill.y) }

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 20; anchors.rightMargin: 16; spacing: 12
                    Canvas {
                        width: 18; height: 18
                        onPaint: { var ctx = getContext("2d"); ctx.clearRect(0, 0, 18, 18); ctx.strokeStyle = lWin.accentCol; ctx.lineWidth = 2; ctx.beginPath(); ctx.arc(8, 8, 5.5, 0, Math.PI * 2); ctx.stroke(); ctx.beginPath(); ctx.moveTo(12, 12); ctx.lineTo(16, 16); ctx.stroke() }
                    }
                    TextInput {
                        id: searchInp; Layout.fillWidth: true
                        text: root.query; color: "#ffffff"; font.pixelSize: 16; font.bold: true; selectionColor: lWin.accentCol
                        onTextChanged: { root.query = text; if (root.filteredApps.length <= 1) root.virtualIndex = Math.round(root.visualIndex); else root.jumpToIndex(0) }
                        Keys.onEscapePressed: HibikiState.launcherOpen = false
                        Keys.onReturnPressed: root.launchCurrent()
                        Keys.onEnterPressed: root.launchCurrent()
                        Keys.onLeftPressed: root.stepSelection(-1)
                        Keys.onRightPressed: root.stepSelection(1)
                        Keys.onTabPressed: root.stepSelection(1)
                        Text { visible: searchInp.text === ""; text: "Поиск приложений, = калькулятор, > команда..."; color: "#8fa4b8"; font.pixelSize: 15 }
                    }
                    Text {
                        text: root.isCalc ? "CALC" : (root.isCmd ? "SHELL" : (root.filteredApps.length + " шт"))
                        color: lWin.accentCol; font.pixelSize: 11; font.bold: true
                    }
                }
            }

            Rectangle {
                visible: root.isCalc || root.isCmd
                anchors { horizontalCenter: parent.horizontalCenter; top: searchPill.bottom; topMargin: 32 }
                width: 440; height: 110; radius: HibikiState.uiTheme === "m3" ? 20 : 28
                color: "transparent"; border.width: 1.5; border.color: lWin.accentCol
                IceShaderLayer { cornerRadius: parent.radius; intensity: 0.9; topBarOffset: 0; screenName: lWin.scrName; screenPos: Qt.point(parent.x, parent.y) }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 4
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.isCalc ? "РЕЗУЛЬТАТ (ENTER — СКОПИРОВАТЬ)" : "ВЫПОЛНИТЬ КОМАНДУ В ОБОЛОЧКЕ"; color: "#98a8b8"; font.pixelSize: 10; font.bold: true }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.isCalc ? root.calcResult : root.query.trim().slice(1).trim(); color: "#ffffff"; font.pixelSize: 28; font.bold: true }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.launchCurrent() }
            }
            Item {
                id: arcStage
                visible: !root.isCalc && !root.isCmd
                anchors { horizontalCenter: parent.horizontalCenter; top: searchPill.bottom; topMargin: 24 }
                width: 1180; height: 300

                Repeater {
                    model: root.filteredApps
                    delegate: Item {
                        id: cardItem
                        required property var modelData
                        required property int index

                        property int total: root.filteredApps.length
                        // Кратчайшее циклическое смещение относительно плавного visualIndex
                        property real normVis: total > 0 ? (((root.visualIndex % total) + total) % total) : 0
                        property real rawDiff: index - normVis
                        property real offset: total <= 1 ? 0
                            : (total >= 4
                                ? (rawDiff - Math.round(rawDiff / total) * total)
                                : (rawDiff > total / 2 ? rawDiff - total : (rawDiff < -total / 2 ? rawDiff + total : rawDiff)))
                        property real absOff: Math.abs(offset)
                        property bool isCenter: Math.abs(index - root.selectedIndex) === 0

                        visible: absOff <= 3.6
                        z: 20 - Math.round(absOff * 3)
                        width: 168; height: 204
                        x: (arcStage.width - width) / 2 + offset * 158
                        property real focusBoost: Math.max(0.0, 1.0 - absOff)
                        property real launchPop: (cardItem.isCenter && root.launchingPulse) ? 1.0 : 0.0
                        Behavior on launchPop { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                        y: 26 + Math.pow(absOff, 1.65) * 16 - focusBoost * 18 - launchPop * 14
                        scale: Math.max(0.68, 0.96 - absOff * 0.10 + focusBoost * 0.18 + launchPop * 0.12)
                        rotation: offset * 5.8
                        opacity: Math.max(0.0, Math.min(1.0, 1.15 - absOff * 0.24 - (root.launchingPulse && !cardItem.isCenter ? 0.45 : 0)))

                        Rectangle {
                            anchors.fill: parent
                            radius: HibikiState.uiTheme === "m3" ? 20 : 28
                            color: "transparent"
                            border.width: cardItem.isCenter ? 1.8 : 1
                            border.color: cardItem.isCenter ? lWin.accentCol : "#44ffffff"
                            clip: true

                            IceShaderLayer {
                                cornerRadius: parent.radius
                                intensity: cardItem.isCenter ? 0.95 : 0.72
                                topBarOffset: 0
                                customBaseColor: HibikiState.uiTheme === "m3" ? HibikiState.m3Surface : (HibikiState.uiTheme === "liquid" ? "#1e141c2a" : "#36162030")
                                screenName: lWin.scrName
                                screenPos: Qt.point(
                                    (lWin.width - arcStage.width) / 2 + cardItem.x,
                                    arcStage.y + cardItem.y
                                )
                            }

                            Rectangle {
                                anchors.fill: parent; radius: parent.radius
                                visible: HibikiState.uiTheme !== "m3"
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: cardItem.isCenter ? Qt.alpha(lWin.accentCol, 0.28) : "#2cffffff" }
                                    GradientStop { position: 0.35; color: "#08ffffff" }
                                    GradientStop { position: 0.80; color: "transparent" }
                                    GradientStop { position: 1.0; color: "#2805080e" }
                                }
                            }
                            Rectangle {
                                anchors.fill: parent; anchors.margins: 1.5; radius: Math.max(4, parent.radius - 1.5)
                                color: "transparent"
                                visible: HibikiState.uiTheme !== "m3"
                                border.width: 1
                                border.color: cardItem.isCenter ? Qt.alpha(lWin.accentCol, 0.55) : "#24ffffff"
                            }

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 16; spacing: 10
                                Item { Layout.fillHeight: true }
                                Image {
                                    readonly property int icoSz: 54 + Math.round(cardItem.focusBoost * 18)
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.preferredWidth: icoSz
                                    Layout.preferredHeight: icoSz
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    source: cardItem.modelData && cardItem.modelData.icon ? Quickshell.iconPath(cardItem.modelData.icon, "application-x-executable") : ""
                                    sourceSize.width: 96; sourceSize.height: 96
                                }
                                Text {
                                    Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                                    text: cardItem.modelData ? (cardItem.modelData.name || "") : ""
                                    color: "#ffffff"; font.pixelSize: cardItem.isCenter ? 15 : 13; font.bold: true
                                    elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.WordWrap
                                }
                                Text {
                                    visible: cardItem.isCenter
                                    Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                                    text: cardItem.modelData ? (cardItem.modelData.genericName || cardItem.modelData.comment || "Запустить") : ""
                                    color: "#98a8b8"; font.pixelSize: 11; elide: Text.ElideRight
                                }
                                Item { Layout.fillHeight: true }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (cardItem.isCenter) root.launchCurrent()
                                    else root.jumpToIndex(cardItem.index)
                                }
                            }
                        }
                    }
                }
            }
            }
        }
    }
}
