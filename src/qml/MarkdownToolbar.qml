import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import StickersApp
import "../code/markdownEdit.js" as MarkdownEdit

// Markdown formatting toolbar for StickerWindow's edit TextArea (see
// Version-1.1.0.md's "Barra de herramientas Markdown" section). Every
// action operates on `target` (the TextArea) via its own
// insert()/remove()/select() -- not by reassigning `target.text` wholesale
// -- to keep the TextArea's native undo stack and cursor/selection
// tracking intact instead of fighting them.
//
// Toggle semantics (spec: "si el texto ya tiene el formato, al pulsar se
// quita"): inline markers (bold/italic/strike/code) check the two
// characters immediately surrounding the selection; block/line prefixes
// (headings/quote/lists) check every selected line already has the prefix.
// Both strip on match, apply otherwise. Code block toggling checks whether
// the selection itself is exactly ``` ... ``` fenced.
Item {
    id: root

    property TextArea target: null
    // The overflow Menu (compact mode's "▾"), the callout Menu and the table
    // Popup legitimately take focus away from `target` while open -- exposed so
    // StickerWindow.qml can tell "focus left because one of these is waiting
    // for a pick" apart from "focus left for real". `visible`, not `opened`:
    // `opened` only flips once the opening transition finishes, by which time
    // target's focus is already gone.
    readonly property bool popupOpen: overflowMenu.visible || calloutMenu.visible || tablePopup.visible

    // Indenting lives in StickerWindow.qml, shared with Tab / Shift+Tab.
    signal indentRequested(bool outdent)

    implicitHeight: 34

    // Progressive right-to-left collapse: buttons disappear one at a time
    // starting from the end of `actions` as the toolbar narrows (the app's
    // own minimum sticker width, 210px, can't fit anywhere near the full
    // 17-button row, so this is the common case, not an edge case), rather
    // than a fixed "compact set" jumping in at one breakpoint. Estimated
    // analytically (button ≈28px, separator ≈1px, +2px RowLayout spacing
    // between every pair) instead of actually laying out and measuring --
    // simpler, and the two Button components below use the same fixed
    // implicitWidth this estimate assumes.
    readonly property int buttonW: 28
    readonly property int sepW: 1
    readonly property int itemSpacing: 2
    readonly property int overflowW: 26
    readonly property int rowMargins: 8 // left+right anchors margins below

    function actionWidth(action) {
        return action.separator ? sepW : buttonW
    }

    readonly property int visibleCount: computeVisibleCount()

    function computeVisibleCount() {
        var avail = width - rowMargins
        var full = 0
        for (var i = 0; i < actions.length; i++) {
            full += actionWidth(actions[i]) + (i > 0 ? itemSpacing : 0)
        }
        if (full <= avail) return actions.length

        avail -= overflowW + itemSpacing
        var w = 0
        var count = 0
        for (var j = 0; j < actions.length; j++) {
            var addW = actionWidth(actions[j]) + (count > 0 ? itemSpacing : 0)
            if (w + addW > avail) break
            w += addW
            count = j + 1
        }
        // Never leave a separator dangling as the last visible item.
        while (count > 0 && actions[count - 1].separator) count--
        return count
    }

    SystemPalette { id: pal }

    // DEPRECATED: never called anywhere in the codebase. Candidate for
    // removal in a future cleanup.
    function hasFocusTarget() {
        return target !== null
    }

    // -- Edits computed by markdownEdit.js ----------------------------------

    function applyEdit(edit) {
        if (edit.replacement !== target.text.substring(edit.start, edit.end)) {
            target.remove(edit.start, edit.end)
            target.insert(edit.start, edit.replacement)
        }
        target.select(edit.selStart, edit.selEnd)
        target.forceActiveFocus()
    }

    function toggleInline(style) {
        if (target) applyEdit(MarkdownEdit.toggleInline(target.text, target.selectionStart, target.selectionEnd, style))
    }

    function clearFormat() {
        if (target) applyEdit(MarkdownEdit.clearFormat(target.text, target.selectionStart, target.selectionEnd))
    }

    function insertCallout(type) {
        if (target) applyEdit(MarkdownEdit.insertCallout(target.text, target.selectionStart, target.selectionEnd, type))
    }

    function insertFootnote() {
        if (target) applyEdit(MarkdownEdit.insertFootnote(target.text, target.selectionEnd))
    }

    function insertDate() {
        if (!target) return
        var date = new Date().toLocaleString(Qt.locale(I18n.languageCode), Locale.ShortFormat)
        var start = target.selectionStart
        target.remove(start, target.selectionEnd)
        target.insert(start, date)
        target.cursorPosition = start + date.length
        target.forceActiveFocus()
    }

    function undoEdit() {
        if (!target) return
        target.undo()
        target.forceActiveFocus()
    }

    function redoEdit() {
        if (!target) return
        target.redo()
        target.forceActiveFocus()
    }

    function actionEnabled(id) {
        if (!target) return false
        if (id === "undo") return target.canUndo
        if (id === "redo") return target.canRedo
        return true
    }

    // -- Per-line prefix toggle (quote, bullet list, task list) -------------

    function selectedLineRange() {
        var full = target.text
        var start = target.selectionStart
        var end = target.selectionEnd
        var lineStart = full.lastIndexOf("\n", start - 1) + 1
        var lineEnd = full.indexOf("\n", end > start ? end - 1 : end)
        if (lineEnd === -1) lineEnd = full.length
        return { lineStart: lineStart, lineEnd: lineEnd }
    }

    function toggleLinePrefix(prefix) {
        if (!target) return
        var full = target.text
        var range = selectedLineRange()
        var block = full.substring(range.lineStart, range.lineEnd)
        var lines = block.split("\n")
        var allHavePrefix = lines.every(function(l) { return l.indexOf(prefix) === 0 })
        var newLines = lines.map(function(l) {
            if (allHavePrefix) return l.substring(prefix.length)
            return l.indexOf(prefix) === 0 ? l : prefix + l
        })
        var newBlock = newLines.join("\n")
        target.remove(range.lineStart, range.lineEnd)
        target.insert(range.lineStart, newBlock)
        target.select(range.lineStart, range.lineStart + newBlock.length)
        target.forceActiveFocus()
    }

    function toggleNumberedList() {
        if (!target) return
        var full = target.text
        var range = selectedLineRange()
        var block = full.substring(range.lineStart, range.lineEnd)
        var lines = block.split("\n")
        var re = /^\d+\.\s/
        var allNumbered = lines.every(function(l) { return re.test(l) })
        var newLines
        if (allNumbered) {
            newLines = lines.map(function(l) { return l.replace(re, "") })
        } else {
            var n = 1
            newLines = lines.map(function(l) { return (n++) + ". " + l.replace(re, "") })
        }
        var newBlock = newLines.join("\n")
        target.remove(range.lineStart, range.lineEnd)
        target.insert(range.lineStart, newBlock)
        target.select(range.lineStart, range.lineStart + newBlock.length)
        target.forceActiveFocus()
    }

    // Cycles/replaces rather than stacking: applying H2 to an H1 line
    // replaces the "# " with "## " instead of producing "# ## ".
    function toggleHeading(level) {
        if (!target) return
        var prefix = "#".repeat(level) + " "
        var full = target.text
        var range = selectedLineRange()
        var block = full.substring(range.lineStart, range.lineEnd)
        var lines = block.split("\n")
        var headingRe = /^#{1,6}\s+/
        var allMatch = lines.every(function(l) { return l.indexOf(prefix) === 0 })
        var newLines = lines.map(function(l) {
            var stripped = l.replace(headingRe, "")
            return allMatch ? stripped : (prefix + stripped)
        })
        var newBlock = newLines.join("\n")
        target.remove(range.lineStart, range.lineEnd)
        target.insert(range.lineStart, newBlock)
        target.select(range.lineStart, range.lineStart + newBlock.length)
        target.forceActiveFocus()
    }

    // -- Fenced code block ----------------------------------------------------

    function toggleCodeBlock() {
        if (!target) return
        var start = target.selectionStart
        var end = target.selectionEnd
        var full = target.text
        var selected = full.substring(start, end)
        if (selected.length >= 6 && selected.indexOf("```") === 0 && selected.lastIndexOf("```") === selected.length - 3) {
            var inner = selected.replace(/^```\n?/, "").replace(/\n?```$/, "")
            target.remove(start, end)
            target.insert(start, inner)
            target.select(start, start + inner.length)
        } else if (start === end) {
            target.insert(start, "```\n\n```")
            target.cursorPosition = start + 4
        } else {
            target.remove(start, end)
            target.insert(start, "```\n" + selected + "\n```")
            target.select(start, start + selected.length + 8)
        }
        target.forceActiveFocus()
    }

    function insertHorizontalRule() {
        if (!target) return
        var pos = target.cursorPosition
        var full = target.text
        var needsNewlineBefore = pos > 0 && full.charAt(pos - 1) !== "\n"
        target.insert(pos, (needsNewlineBefore ? "\n" : "") + "---\n")
        target.forceActiveFocus()
    }

    // -- Insertions: link, image, table --------------------------------------

    function insertLink() {
        if (!target) return
        var start = target.selectionStart
        var end = target.selectionEnd
        var full = target.text
        if (start === end) {
            target.insert(start, "[texto](url)")
            target.select(start + 1, start + 6)
        } else {
            var selected = full.substring(start, end)
            target.remove(start, end)
            target.insert(start, "[" + selected + "](url)")
            var urlStart = start + selected.length + 3
            target.select(urlStart, urlStart + 3)
        }
        target.forceActiveFocus()
    }

    function insertImage() {
        if (!target) return
        var start = target.selectionStart
        var end = target.selectionEnd
        var full = target.text
        if (start === end) {
            target.insert(start, "![alt](url)")
            target.select(start + 2, start + 5)
        } else {
            var selected = full.substring(start, end)
            target.remove(start, end)
            target.insert(start, "![" + selected + "](url)")
            var urlStart = start + selected.length + 4
            target.select(urlStart, urlStart + 3)
        }
        target.forceActiveFocus()
    }

    function insertTable(rows, cols) {
        if (!target) return
        var header = "|"
        var sep = "|"
        for (var c = 0; c < cols; c++) {
            header += " Col " + (c + 1) + " |"
            sep += " --- |"
        }
        var lines = [header, sep]
        for (var r = 0; r < rows; r++) {
            var row = "|"
            for (var c2 = 0; c2 < cols; c2++) row += "     |"
            lines.push(row)
        }
        var table = lines.join("\n") + "\n"
        var pos = target.cursorPosition
        var full = target.text
        var needsNewlineBefore = pos > 0 && full.charAt(pos - 1) !== "\n"
        target.insert(pos, (needsNewlineBefore ? "\n" : "") + table)
        target.forceActiveFocus()
    }

    // -- Keyboard shortcuts ---------------------------------------------------
    // Only the three the roadmap names explicitly (Ctrl+B/I/K) have a fixed
    // convention to match; the rest are this component's own reasonable,
    // non-conflicting picks. All scoped to this window only, and only live
    // while the toolbar itself is actually showing.

    Shortcut { sequence: "Ctrl+B"; enabled: root.visible; onActivated: root.toggleInline("bold") }
    Shortcut { sequence: "Ctrl+I"; enabled: root.visible; onActivated: root.toggleInline("italic") }
    Shortcut { sequence: "Ctrl+U"; enabled: root.visible; onActivated: root.toggleInline("underline") }
    Shortcut { sequence: "Ctrl+Shift+X"; enabled: root.visible; onActivated: root.toggleInline("strike") }
    Shortcut { sequence: "Ctrl+Shift+C"; enabled: root.visible; onActivated: root.toggleInline("code") }
    Shortcut { sequence: "Ctrl+K"; enabled: root.visible; onActivated: root.insertLink() }
    Shortcut { sequence: "Ctrl+Alt+1"; enabled: root.visible; onActivated: root.toggleHeading(1) }
    Shortcut { sequence: "Ctrl+Alt+2"; enabled: root.visible; onActivated: root.toggleHeading(2) }
    Shortcut { sequence: "Ctrl+Alt+3"; enabled: root.visible; onActivated: root.toggleHeading(3) }
    Shortcut { sequence: "Ctrl+Shift+8"; enabled: root.visible; onActivated: root.toggleLinePrefix("- ") }
    Shortcut { sequence: "Ctrl+Shift+7"; enabled: root.visible; onActivated: root.toggleNumberedList() }
    Shortcut { sequence: "Ctrl+Shift+9"; enabled: root.visible; onActivated: root.toggleLinePrefix("- [ ] ") }
    Shortcut { sequence: "Ctrl+Shift+."; enabled: root.visible; onActivated: root.toggleLinePrefix("> ") }
    Shortcut { sequence: "Ctrl+Shift+K"; enabled: root.visible; onActivated: root.toggleCodeBlock() }
    Shortcut { sequence: "Ctrl+Shift+H"; enabled: root.visible; onActivated: root.insertHorizontalRule() }

    // -- UI ---------------------------------------------------------------------

    // Definition table for every action -- both the full and compact rows,
    // plus the overflow menu, are built from this single list instead of
    // three separately hand-written button sets that could drift out of
    // sync with each other.
    // Order IS priority: the progressive collapse above hides from the end
    // of this list first, so the most-wanted actions (matching what the
    // roadmap names as the always-visible set: Negrita, Cursiva, Enlace,
    // Código en línea, Cita) come first and survive longest; everything
    // else follows in decreasing importance.
    readonly property var actions: [
        { id: "bold", label: "B", bold: true, tip: I18n.t("MarkdownToolbar.bold") + " (Ctrl+B)", run: function() { toggleInline("bold") } },
        { id: "italic", label: "I", italic: true, tip: I18n.t("MarkdownToolbar.italic") + " (Ctrl+I)", run: function() { toggleInline("italic") } },
        { id: "underline", label: "U", underline: true, tip: I18n.t("MarkdownToolbar.underline") + " (Ctrl+U)", run: function() { toggleInline("underline") } },
        { id: "strike", label: "S", strike: true, tip: I18n.t("MarkdownToolbar.strike") + " (Ctrl+Shift+X)", run: function() { toggleInline("strike") } },
        { id: "sep1", separator: true },
        { id: "link", label: "🔗", tip: I18n.t("MarkdownToolbar.link") + " (Ctrl+K)", run: function() { insertLink() } },
        { id: "code", label: "</>", tip: I18n.t("MarkdownToolbar.code") + " (Ctrl+Shift+C)", run: function() { toggleInline("code") } },
        { id: "quote", label: "❝", tip: I18n.t("MarkdownToolbar.quote") + " (Ctrl+Shift+.)", run: function() { toggleLinePrefix("> ") } },
        { id: "sep2", separator: true },
        { id: "undo", label: "↶", tip: I18n.t("MarkdownToolbar.undo") + " (Ctrl+Z)", run: function() { undoEdit() } },
        { id: "redo", label: "↷", tip: I18n.t("MarkdownToolbar.redo") + " (Ctrl+Shift+Z)", run: function() { redoEdit() } },
        { id: "clear", label: "Tx", tip: I18n.t("MarkdownToolbar.clearFormat"), run: function() { clearFormat() } },
        { id: "sep3", separator: true },
        { id: "h1", label: "H1", tip: I18n.t("MarkdownToolbar.h1") + " (Ctrl+Alt+1)", run: function() { toggleHeading(1) } },
        { id: "h2", label: "H2", tip: I18n.t("MarkdownToolbar.h2") + " (Ctrl+Alt+2)", run: function() { toggleHeading(2) } },
        { id: "h3", label: "H3", tip: I18n.t("MarkdownToolbar.h3") + " (Ctrl+Alt+3)", run: function() { toggleHeading(3) } },
        { id: "sep4", separator: true },
        { id: "bullets", label: "•", tip: I18n.t("MarkdownToolbar.bullets") + " (Ctrl+Shift+8)", run: function() { toggleLinePrefix("- ") } },
        { id: "numbered", label: "1.", tip: I18n.t("MarkdownToolbar.numbered") + " (Ctrl+Shift+7)", run: function() { toggleNumberedList() } },
        { id: "tasks", label: "☑", tip: I18n.t("MarkdownToolbar.tasks") + " (Ctrl+Shift+9)", run: function() { toggleLinePrefix("- [ ] ") } },
        { id: "outdent", label: "⇤", tip: I18n.t("MarkdownToolbar.outdent") + " (Shift+Tab)", run: function() { indentRequested(true) } },
        { id: "indent", label: "⇥", tip: I18n.t("MarkdownToolbar.indent") + " (Tab)", run: function() { indentRequested(false) } },
        { id: "sep5", separator: true },
        { id: "image", label: "🖼", tip: I18n.t("MarkdownToolbar.image"), run: function() { insertImage() } },
        { id: "table", label: "⊞", tip: I18n.t("MarkdownToolbar.table"), run: function() { tablePopup.open() } },
        { id: "callout", label: "❗", tip: I18n.t("MarkdownToolbar.callout"), run: function() { calloutMenu.popup() } },
        { id: "footnote", label: "¹", tip: I18n.t("MarkdownToolbar.footnote"), run: function() { insertFootnote() } },
        { id: "date", label: "📅", tip: I18n.t("MarkdownToolbar.date"), run: function() { insertDate() } },
        { id: "sep6", separator: true },
        { id: "codeblock", label: "{ }", tip: I18n.t("MarkdownToolbar.codeblock") + " (Ctrl+Shift+K)", run: function() { toggleCodeBlock() } },
        { id: "hr", label: "―", tip: I18n.t("MarkdownToolbar.hr") + " (Ctrl+Shift+H)", run: function() { insertHorizontalRule() } }
    ]

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        spacing: 2

        Repeater {
            model: root.actions

            delegate: Loader {
                required property var modelData
                required property int index
                sourceComponent: modelData.separator ? sepComp : buttonComp
                visible: index < root.visibleCount
                onLoaded: {
                    if (!modelData.separator) {
                        item.buttonData = modelData
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        Button {
            text: "▾"
            flat: true
            visible: root.visibleCount < root.actions.length
            implicitWidth: 26
            implicitHeight: 26
            // Clicking this button must not steal keyboard focus away from
            // the edit TextArea -- StickerWindow.qml's editArea treats any
            // focus loss as "the user is done editing" and saves+closes on
            // it, which fired on every toolbar click before this.
            focusPolicy: Qt.NoFocus
            onClicked: overflowMenu.popup()
            Accessible.name: I18n.t("MarkdownToolbar.moreOptions")
            ToolTip.visible: hovered
            ToolTip.text: I18n.t("MarkdownToolbar.moreOptionsShort")
            ToolTip.delay: 400
        }
    }

    Component {
        id: sepComp
        Rectangle {
            width: 1
            height: 20
            Layout.alignment: Qt.AlignVCenter
            color: pal.mid
        }
    }

    Component {
        id: buttonComp
        Button {
            id: actionButton
            property var buttonData: null
            text: buttonData ? buttonData.label : ""
            flat: true
            implicitWidth: 28
            implicitHeight: 26
            font.bold: buttonData ? !!buttonData.bold : false
            font.italic: buttonData ? !!buttonData.italic : false
            font.underline: buttonData ? !!buttonData.underline : false
            font.strikeout: buttonData ? !!buttonData.strike : false
            enabled: buttonData ? root.actionEnabled(buttonData.id) : false
            // See the "▾" button's own comment above -- same reason.
            focusPolicy: Qt.NoFocus
            onClicked: if (buttonData) buttonData.run()
            Accessible.name: buttonData ? buttonData.tip : ""
            ToolTip.visible: hovered
            ToolTip.text: buttonData ? buttonData.tip : ""
            ToolTip.delay: 400
        }
    }

    Menu {
        id: overflowMenu
        Repeater {
            model: root.actions.slice(root.visibleCount).filter(function(a) { return !a.separator })
            delegate: MenuItem {
                required property var modelData
                enabled: root.actionEnabled(modelData.id)
                text: modelData.label + "  " + modelData.tip.replace(/\s*\([^)]*\)/, "")
                onTriggered: modelData.run()
            }
        }
    }

    Menu {
        id: calloutMenu
        onClosed: if (root.target) root.target.forceActiveFocus()
        Repeater {
            model: ["NOTE", "TIP", "IMPORTANT", "WARNING", "CAUTION"]
            delegate: MenuItem {
                required property string modelData
                text: modelData
                onTriggered: root.insertCallout(modelData)
            }
        }
    }

    Popup {
        id: tablePopup
        onClosed: if (root.target) root.target.forceActiveFocus()
        x: (root.width - width) / 2
        y: root.height
        modal: true
        focus: true

        ColumnLayout {
            spacing: 8

            Label { text: I18n.t("MarkdownToolbar.table.insertTitle") ; font.bold: true }

            RowLayout {
                spacing: 8
                Label { text: I18n.t("MarkdownToolbar.table.rows") }
                SpinBox { id: rowsSpin; from: 1; to: 20; value: 2 }
                Label { text: I18n.t("MarkdownToolbar.table.columns") }
                SpinBox { id: colsSpin; from: 1; to: 10; value: 2 }
            }

            Button {
                Layout.alignment: Qt.AlignRight
                text: I18n.t("MarkdownToolbar.table.insert")
                highlighted: true
                onClicked: {
                    root.insertTable(rowsSpin.value, colsSpin.value)
                    tablePopup.close()
                }
            }
        }
    }
}
