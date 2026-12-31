import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import StickersApp
import "StickerManager.js" as Manager
import "SettingsManager.js" as Settings
import Stickers.KWin as KWin
import Stickers.System as System

Window {
    id: mainWindow

    property string stickerId: "001"
    property string stickerName: ""
    property string stickerText: "Nuevo sticker..."
    property string stickerColor: "#FFD700"
    property string stickerFontFamily: "Sans Serif"
    property int stickerFontSize: 10
    property int posX: 100
    property int posY: 100
    property int posWidth: 300
    property int posHeight: 250
    property bool stickerPinned: false
    // Drives which of the two ScrollViews below (preview vs edit) is shown.
    // Replaces the old "editArea.visible" flag now that editArea lives
    // inside a ScrollView -- toggling a ScrollView's own child's visible
    // property does not affect the ScrollView's rendering, so the flag has
    // to live one level up and drive both ScrollViews' visible bindings.
    property bool editing: false
    onEditingChanged: {
        if (!editing) return
        editArea.forceActiveFocus()
        // An untouched new sticker: typing replaces the placeholder.
        if (stickerText === Manager.DEFAULT_STICKER_TEXT) editArea.selectAll()
    }
    // Shared by editArea's onActiveFocusChanged and the overflow-menu
    // watcher below -- only actually commits if editArea still doesn't
    // have focus at the moment this runs (both callers defer/wait exactly
    // so a toolbar action's own target.forceActiveFocus() gets a chance to
    // run first).
    function commitEditIfFocusLost() {
        if (!editing || editArea.activeFocus) return
        stickerText = editArea.text
        Manager.updateText(stickerId, editArea.text)
        if (appRoot) {
            appRoot.refreshNoteList()
        }
        editing = false
    }
    // Per-window session toggle, seeded from the Settings default but not
    // itself persisted -- matches how "editing" mode itself isn't
    // persisted either. The roadmap's own "Botón de mostrar/ocultar barra
    // de herramientas Markdown".
    property bool toolbarVisible: Settings.get().behavior.markdownToolbarVisibleByDefault
    // Sticker windows are ordinary managed KWin toplevels, closable via
    // Alt+F4, KWin's window-operations menu, or a task switcher -- not just
    // this app's own "✕" button. Any of those must also unregister the
    // window from Main.qml's openWindows registry, or a stale (but truthy)
    // entry is left behind and the next "Abrir" from the tray finds a
    // window that's no longer visible, silently failing to reopen it. This
    // fires in addition to the "✕" button's own explicit unregisterWindow
    // call and the delete dialog's explicit call; calling unregisterWindow
    // twice for the same id is harmless (it's just `delete openWindows[id]`,
    // idempotent).
    //
    // stickerWindowClosed() also persists visible=false for this sticker, so
    // it stays closed on the next launch (see Main.qml for why that write
    // is deferred).
    onClosing: if (appRoot) appRoot.stickerWindowClosed(stickerId)
    // Window (unlike Item) has no QML-visible "parent" property, so
    // mainWindow.parent.createNewSticker(...) -- the brief's literal "+"
    // button handler -- evaluates mainWindow.parent as undefined and
    // throws "TypeError: Cannot call method 'createNewSticker' of
    // undefined" (confirmed via journalctl when actually clicking "+").
    // createObject(root, {...}) in Main.qml only sets root as this
    // window's QObject parent for lifetime management, which QML does not
    // surface as a readable "parent" property on a Window. An explicit
    // reference, set from Main.qml at creation time, is required instead.
    property var appRoot: null

    // Set once a resize grip is used. Saving on size changes (not only on
    // KWin's end-of-resize notice) keeps the size on other window managers;
    // the flag keeps sizes the compositor imposes on its own out of it.
    property bool userResized: false
    onWidthChanged: if (userResized) sizeTimer.restart()
    onHeightChanged: if (userResized) sizeTimer.restart()

    Timer {
        id: sizeTimer
        interval: 300
        onTriggered: Manager.updateSize(mainWindow.stickerId, mainWindow.width, mainWindow.height)
    }

    width: posWidth
    height: posHeight
    minimumWidth: 210
    minimumHeight: 120
    x: posX
    y: posY
    visible: true
    // No Qt.WindowStaysOnTopHint: stickers are meant to stack like any other
    // window. Wayland clients can't request "keep above" at all, so the hint
    // was silently ignored there -- but under Plasma X11 KWin honored it and
    // every sticker floated over every other application.
    flags: Qt.FramelessWindowHint
    color: "transparent"
    // Unique per window so KWin window rules can address one specific
    // sticker (matched by wmclass + title together) instead of every
    // window this app creates — needed now that "all desktops" becomes
    // a per-sticker opt-in (pin) instead of an app-wide static rule.
    title: "Sticker " + stickerId

    // Persist real position when a drag ends, then write a KWin position
    // rule so the window opens there again on the next launch.
    //
    // startSystemMove() (see the header MouseArea below) hands the whole
    // interactive-move gesture off to the compositor -- there is no
    // onReleased on that MouseArea to hook a persist call to. The original
    // plan here (see git history / task brief) was to watch this Window's
    // x/y as a "something moved, check again shortly" trigger instead, the
    // same way the original MVP's best-effort mechanism did. Real-drag
    // testing during this task (a genuine synthetic hardware-level drag,
    // cross-checked against KWin's own frameGeometry as ground truth)
    // falsified that plan: mainWindow.x/y never changes at all after the
    // window is first mapped, not even across a drag that KWin confirms
    // really moved the window on screen. Wayland gives clients no absolute-
    // position feedback, and -- unlike the one-time startup artifact the
    // original code guarded against -- nothing ever updates x/y again
    // afterward on this Qt6/KWin/Wayland stack. So there is no Qt/QML-side
    // signal at all to hook a "the drag just ended" trigger to; onXChanged/
    // onYChanged simply never fire post-startup, and neither does
    // onReleased.
    //
    // KWin.KWinBridge.moveFinished fixes this from the KWin side instead of
    // the Qt side: KWinBridge (see kwinbridge.h/.cpp's startPositionWatch()
    // and receiveMoveFinished()) runs a small persistent KWin script that
    // connects to interactiveMoveResizeFinished on every sticker window --
    // a signal KWin itself fires when an interactive move/resize grab ends,
    // independent of Wayland's client-facing protocol, confirmed by direct
    // signal-probing plus a real drag during this task's verification. That
    // script calls back over D-Bus, which KWinBridge re-emits as
    // moveFinished(windowTitle) for QML to listen to here.
    property bool positionDirty: false

    Connections {
        target: KWin.KWinBridge
        function onMoveFinished(windowTitle) {
            if (windowTitle !== mainWindow.title) return
            positionDirty = true
            persistTimer.restart()
        }
    }

    Timer {
        id: persistTimer
        interval: 300
        onTriggered: {
            if (positionDirty) {
                // KWin reports the end of a resize the same way as a move.
                Manager.updateSize(stickerId, mainWindow.width, mainWindow.height)
                var realPos = KWin.KWinBridge.queryRealGeometry(mainWindow.title)
                // KWinBridge::queryRealGeometry() (src/kwinbridge.cpp) uses
                // QPointF(-1, -1) as its one and only *failure* sentinel --
                // every early-return path there (query already in flight,
                // script file failed to open, loadScript() returned a bad
                // id, or the 2s timeout elapsed with no receiveGeometry()
                // callback) falls through to that same `return received ?
                // result : QPointF(-1, -1);`. A sign-based check here
                // (`realPos.x >= 0 && realPos.y >= 0`) was wrong: on a real
                // multi-monitor layout where a screen sits left of or above
                // the primary monitor, KWin's frameGeometry legitimately
                // reports negative x/y for windows on that screen, so a
                // sign check would silently reject every real (successful)
                // geometry read there too, and that sticker would never
                // persist a position or get a position rule at all. Compare
                // against the sentinel value exactly instead of testing
                // sign. (A real, successful read could coincidentally be
                // exactly (-1,-1) only in the practically-impossible case of
                // a window whose true position is that exact pixel -- not
                // worth guarding further, and matches how the C++ side
                // already treats (-1,-1) as the one and only sentinel.)
                if (realPos.x !== -1 || realPos.y !== -1) {
                    Manager.updatePosition(stickerId, realPos.x, realPos.y)
                    KWin.KWinBridge.updatePositionRule(stickerId, mainWindow.title, realPos.x, realPos.y)
                }
                positionDirty = false
            }
        }
    }

    Rectangle {
        id: stickerContainer
        anchors.fill: parent
        color: stickerColor
        radius: 8

        ResizeHandles {
            anchors.fill: parent
            z: 10
            target: mainWindow
            onResizeStarted: mainWindow.userResized = true
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                id: header
                Layout.fillWidth: true
                Layout.preferredHeight: 35
                color: Qt.darker(stickerColor, 1.3)
                radius: 8

                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    // drag.target requires a QQuickItem; mainWindow is a
                    // Window (not an Item), so it cannot be a drag target
                    // directly ("Unable to assign ... to QQuickItem" at
                    // component creation, which aborts the whole window).
                    // Manual onPressed/onPositionChanged assignment to
                    // mainWindow.x/y (the original workaround here) was
                    // empirically verified (Task 3) to be a no-op on this
                    // Wayland/KWin session -- assigning position on an
                    // already-mapped xdg-toplevel is not honored by the
                    // compositor, and even the QWindow's own x/y readback
                    // stayed unchanged. startSystemMove() hands the move
                    // off to the compositor instead, which is the
                    // standard, compositor-cooperative way to interactively
                    // move a Wayland top-level.
                    onPressed: (mouse) => {
                        if (mouse.button === Qt.LeftButton) {
                            mainWindow.startSystemMove()
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 8

                    Text {
                        text: "#" + stickerId
                        color: "#333"
                        font.bold: true
                        font.pixelSize: 12
                    }

                    Text {
                        text: "|"
                        color: "#333"
                        font.pixelSize: 12
                    }

                    Text {
                        text: Manager.displayName({ name: stickerName, text: stickerText })
                        color: "#333"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Button {
                        text: "+"
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        onClicked: mainWindow.appRoot.createNewSticker(mainWindow.x, mainWindow.y)
                        Accessible.name: I18n.t("StickerWindow.header.newSticker")
                        ToolTip.visible: hovered
                        ToolTip.text: Accessible.name
                        ToolTip.delay: 400
                    }

                    Button {
                        text: stickerPinned ? "📌" : "📍"
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        // Routed through appRoot.togglePinned() (Main.qml)
                        // rather than duplicating the Manager.updatePinned +
                        // KWinBridge.setPinned calls here -- that's also
                        // what keeps the Stickers Panel's pin icon in sync
                        // without this window needing to know about it.
                        onClicked: mainWindow.appRoot.togglePinned(stickerId)
                        Accessible.name: stickerPinned ? I18n.t("StickerWindow.header.unpin") : I18n.t("StickerWindow.header.pin")
                        ToolTip.visible: hovered
                        ToolTip.text: Accessible.name
                        ToolTip.delay: 400
                    }

                    Button {
                        text: "🎨"
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        onClicked: colorPopup.open()
                        Accessible.name: I18n.t("StickerWindow.header.color")
                        ToolTip.visible: hovered
                        ToolTip.text: Accessible.name
                        ToolTip.delay: 400
                    }

                    Button {
                        text: "📝"
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        visible: mainWindow.editing
                        checkable: true
                        checked: mainWindow.toolbarVisible
                        onCheckedChanged: mainWindow.toolbarVisible = checked
                        Accessible.name: mainWindow.toolbarVisible ? I18n.t("StickerWindow.header.hideToolbar") : I18n.t("StickerWindow.header.showToolbar")
                        ToolTip.visible: hovered
                        ToolTip.text: Accessible.name
                        ToolTip.delay: 400
                    }

                    Button {
                        text: "✕"
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        Accessible.name: I18n.t("StickerWindow.header.close")
                        ToolTip.visible: hovered
                        ToolTip.text: Accessible.name
                        ToolTip.delay: 400
                        onClicked: {
                            // "✕" only closes the window now -- the note
                            // itself is NOT deleted (stickers.json keeps the
                            // record, so it can be reopened from the tray
                            // menu's note list). Deleting is a separate,
                            // confirmed action reachable only from the
                            // Stickers Panel (see Main.qml's confirmDeleteSticker).
                            mainWindow.appRoot.unregisterWindow(stickerId)
                            // close() alone only hides the window -- the QML
                            // object, its persistTimer above, and the
                            // Connections to KWinBridge.moveFinished stay
                            // alive for the rest of the process lifetime
                            // otherwise, a small per-deletion leak in this
                            // long-running autostart daemon. destroy()
                            // actually frees it.
                            mainWindow.close()
                            mainWindow.destroy()
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // Long pasted text (or a note with a big table/code block)
                // used to overflow the sticker's fixed-size bounds with no
                // scrollbar and no clipping, visually spilling out past the
                // sticker's rounded rectangle onto the desktop behind it.
                // ScrollView (wrapping both the preview and the edit area)
                // gives real scrolling plus a scrollbar, and TextArea
                // (unlike a raw TextEdit) auto-scrolls its ScrollView to
                // keep the cursor visible while typing/navigating.
                ScrollView {
                    id: previewScroll
                    anchors.fill: parent
                    // Separation between the sticker's own border and the
                    // rendered text -- the native renderer's leaf (MdRichText)
                    // carries no padding of its own (unlike the old
                    // Text.MarkdownText-based preview, which got this for
                    // free from a per-Text `padding: 10`), so it has to be
                    // applied once here instead, at the scrollable area's edge.
                    anchors.leftMargin: 5
                    anchors.bottomMargin: 3
                    visible: !mainWindow.editing
                    clip: true

                    // A click anywhere without its own job edits: empty space
                    // below a short note, bullets, gaps between blocks. It has
                    // to live on the ScrollView's Flickable: a handler on an
                    // ancestor of the ScrollView never gets the press.
                    TapHandler {
                        parent: previewScroll.contentItem
                        onTapped: (eventPoint) => {
                            var point = previewScroll.contentItem.mapToItem(preview, eventPoint.position.x, eventPoint.position.y)
                            if (!mainWindow.hasOwnClick(preview, point.x, point.y)) {
                                mainWindow.editing = true
                            }
                        }
                    }

                    MarkdownView {
                        id: preview
                        width: previewScroll.availableWidth
                        text: stickerText
                        onEditRequested: mainWindow.editing = true
                        onScrollRequested: (y) => {
                            // ScrollView (Qt Quick Controls 2) auto-wraps a non-Flickable child
                            // in an internal Flickable exposed as `contentItem` -- this is the
                            // documented way to scroll it programmatically. If this doesn't
                            // move the view in your Qt version, use
                            // `previewScroll.ScrollBar.vertical.position = y / preview.height`
                            // instead.
                            previewScroll.contentItem.contentY = y
                        }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    visible: mainWindow.editing
                    spacing: 0

                    MarkdownToolbar {
                        id: markdownToolbar
                        Layout.fillWidth: true
                        visible: mainWindow.toolbarVisible
                        target: editArea

                        onIndentRequested: (outdent) => {
                            mainWindow.indentSelection(outdent)
                            editArea.forceActiveFocus()
                        }

                        // Once a toolbar menu/popup closes -- after a pick
                        // (which already restored focus) or dismissed -- run
                        // the focus check editArea skipped while it was open.
                        onPopupOpenChanged: {
                            if (!popupOpen) {
                                Qt.callLater(mainWindow.commitEditIfFocusLost)
                            }
                        }
                    }

                    ScrollView {
                        id: editScroll
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        TextArea {
                            id: editArea
                            width: editScroll.availableWidth
                            text: stickerText
                            wrapMode: TextArea.Wrap
                            padding: 10
                            font.family: mainWindow.stickerFontFamily
                            font.pixelSize: mainWindow.stickerFontSize
                            // A literal tab (pasted text) is as wide as the four
                            // spaces Tab inserts, not Qt's 80px default.
                            tabStopDistance: editFontMetrics.advanceWidth("    ")

                            FontMetrics {
                                id: editFontMetrics
                                font: editArea.font
                            }

                            // Tab/Shift+Tab indent/outdent by 4 spaces instead of
                            // inserting a literal "\t" -- 4 spaces is what the
                            // Markdown parser needs to nest a sub-list under a
                            // "* " or "1. " item.
                            Keys.onTabPressed: (event) => mainWindow.indentSelection(false)
                            Keys.onBacktabPressed: (event) => mainWindow.indentSelection(true)

                            // Our own context menu instead of relying on
                            // TextArea's built-in one (Qt >= 6.9 only): that
                            // one is a Popup that takes focus, which the
                            // focus-loss commit below read as "done editing"
                            // and closed edit mode before Cut/Copy/Paste could
                            // be picked. Accepting the right press here also
                            // keeps the built-in menu from opening, and leaves
                            // the current selection untouched.
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.RightButton
                                cursorShape: Qt.IBeamCursor
                                onPressed: (mouse) => editContextMenu.popup()
                            }

                            onActiveFocusChanged: {
                                if (activeFocus || !mainWindow.editing) return
                                // Same reason as the overflow menu below: the
                                // context menu legitimately holds focus while
                                // open; its onClosed hands focus back.
                                if (editContextMenu.visible) return
                                // The toolbar's own buttons no longer steal
                                // focus (focusPolicy: Qt.NoFocus). Its
                                // overflow Menu (compact mode's "▾") is a
                                // Popup that DOES legitimately take focus
                                // while open, and stays open for as long as
                                // the user takes to pick something -- a
                                // single deferred tick here would fire
                                // while the menu is still open, closing
                                // editing before the user ever clicks an
                                // item. Skip entirely while it's open; the
                                // Connections block below re-checks once it
                                // actually closes.
                                if (markdownToolbar.popupOpen) return
                                Qt.callLater(mainWindow.commitEditIfFocusLost)
                            }
                        }
                    }
                }
            }
        }
    }

    // Whether the preview has something at (x, y) of `item` that acts on a
    // click by itself: a link, or a MouseArea (footnote backref, <details>).
    function hasOwnClick(item, x, y) {
        var child = item.childAt(x, y)
        while (child) {
            var p = item.mapToItem(child, x, y)
            if (child.linkAt !== undefined && child.linkAt(p.x, p.y) !== "") return true
            if (child.containsMouse !== undefined && child.pressedButtons !== undefined) return true
            x = p.x
            y = p.y
            item = child
            child = item.childAt(x, y)
        }
        return false
    }

    // Indents (or, with outdent, un-indents) every line touched by the
    // selection -- or just the cursor's line -- by 4 spaces. Edits through
    // remove()/insert() like MarkdownToolbar does, so undo keeps working.
    function indentSelection(outdent) {
        var full = editArea.text
        var start = editArea.selectionStart
        var end = editArea.selectionEnd
        if (!outdent && start === end) {
            editArea.insert(start, "    ")
            return
        }
        var lineStart = full.lastIndexOf("\n", start - 1) + 1
        var lineEnd = full.indexOf("\n", end > start ? end - 1 : end)
        if (lineEnd === -1) lineEnd = full.length
        var lines = full.substring(lineStart, lineEnd).split("\n")
        var firstDelta = 0
        var newLines = lines.map(function(l, i) {
            var out = outdent ? l.replace(/^ {1,4}/, "") : "    " + l
            if (i === 0) firstDelta = out.length - l.length
            return out
        })
        var newBlock = newLines.join("\n")
        System.SystemIntegration.replaceText(editArea.textDocument, lineStart, lineEnd, newBlock)
        if (start === end) {
            editArea.cursorPosition = Math.max(lineStart, start + firstDelta)
        } else {
            editArea.select(lineStart, lineStart + newBlock.length)
        }
    }

    Menu {
        id: editContextMenu
        onClosed: if (mainWindow.editing) editArea.forceActiveFocus()

        MenuItem {
            text: I18n.t("StickerWindow.edit.undo")
            enabled: editArea.canUndo
            onTriggered: editArea.undo()
        }
        MenuItem {
            text: I18n.t("StickerWindow.edit.redo")
            enabled: editArea.canRedo
            onTriggered: editArea.redo()
        }
        MenuSeparator {}
        MenuItem {
            text: I18n.t("StickerWindow.edit.cut")
            enabled: editArea.selectedText.length > 0
            onTriggered: editArea.cut()
        }
        MenuItem {
            text: I18n.t("StickerWindow.edit.copy")
            enabled: editArea.selectedText.length > 0
            onTriggered: editArea.copy()
        }
        MenuItem {
            text: I18n.t("StickerWindow.edit.paste")
            enabled: editArea.canPaste
            onTriggered: editArea.paste()
        }
        MenuSeparator {}
        MenuItem {
            text: I18n.t("StickerWindow.edit.selectAll")
            enabled: editArea.length > 0
            onTriggered: editArea.selectAll()
        }
    }

    Popup {
        id: colorPopup
        x: (mainWindow.width - width) / 2
        y: 40
        padding: 8

        ColorPalette {
            onColorSelected: function(selectedColor) {
                // selectedColor arrives as a QML `color` value (the signal
                // parameter is typed `color`, so even the plain hex strings
                // from ColorPalette's swatchColors get converted to a color
                // object before this handler runs). Persisting that object
                // as-is makes JSON.stringify() serialize it as a full
                // {r,g,b,a,...} record instead of a "#rrggbb" string.
                // Storage round-trips through JSON.parse() on the next
                // launch, so Main.qml's createObject() then tries to set
                // the plain-object value onto stickerColor (a `property
                // string`), which QML cannot coerce -- verified empirically
                // as "Could not set initial property stickerColor" in the
                // log, with the sticker silently reverting to its default
                // color. Converting to a hex string here keeps both the
                // live property and the persisted JSON as plain strings.
                var colorStr = selectedColor.toString()
                stickerColor = colorStr
                Manager.updateColor(stickerId, colorStr)
                if (mainWindow.appRoot) {
                    mainWindow.appRoot.refreshNoteList()
                }
                colorPopup.close()
            }
        }
    }
}
