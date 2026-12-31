import QtQuick
import Stickers.System as System
import "../../code/syntaxHighlight.js" as SyntaxHighlight

// Renders "code" nodes (fenced/indented, with syntax highlighting) and
// "math_block" nodes -- LaTeX ($$...$$) and Mermaid (a "code" node with
// lang === "mermaid") degrade to this same unhighlighted monospace box with
// a small label, since neither can be laid out as a real formula/diagram
// without an embedded web engine (see the design doc's rejected approaches).
Rectangle {
    id: root
    property var node: null
    signal editRequested()
    // DEPRECATED: never emitted -- code blocks carry no links. Candidate
    // for removal in a future cleanup.
    signal anchorRequested(string slug)

    readonly property string codeContent: node ? node.content : ""
    readonly property string codeLang: node && node.type === "code" ? node.lang : ""
    readonly property string degradeLabel: {
        if (!node) return ""
        if (node.type === "math_block") return "🧮 Fórmula LaTeX (vista previa no disponible)"
        if (node.type === "code" && node.lang === "mermaid") return "📊 Diagrama Mermaid (vista previa no disponible)"
        return ""
    }

    readonly property var tokenColors: ({
        keyword: "#8250df",
        string: "#0a7d3f",
        comment: "#6e7781",
        number: "#b35900",
        literal: "#0550ae",
        attr: "#0550ae",
        variable: "#8250df",
        type: "#0550ae",
        "diff-add": "#1a7f37",
        "diff-remove": "#cf222e",
        "diff-hunk": "#6e7781",
        plain: "#222222"
    })

    // The system's fixed-width font (what Konsole uses by default).
    readonly property string monoFamily: System.SystemIntegration.fixedFontFamily()

    width: parent ? parent.width : 0
    height: (degradeLabel ? label.implicitHeight + 4 : 0) + codeText.implicitHeight + 16
    color: "#33000000"
    radius: 4

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 8
        spacing: 4

        Text {
            id: label
            visible: root.degradeLabel !== ""
            text: root.degradeLabel
            font.pixelSize: 11
            font.italic: true
            color: "#555"
        }

        // Read-only TextEdit (not Text) so code can be selected and copied --
        // see MdRichText.qml.
        TextEdit {
            id: codeText
            width: parent.width
            readOnly: true
            selectByMouse: true
            textFormat: TextEdit.RichText
            wrapMode: TextEdit.Wrap
            font.family: root.monoFamily
            font.pixelSize: 13 // ~0.9x MdRichText's 14px prose size, per the spec's code-sizing rule
            text: root.node ? SyntaxHighlight.toHtml(SyntaxHighlight.highlight(root.codeContent, root.codeLang),
                                                     root.tokenColors, root.monoFamily) : ""

            HoverHandler { cursorShape: Qt.IBeamCursor }
        }
    }

    // Covers both the code text and the box's padding: pointer handlers on
    // an ancestor still get the press after the TextEdit accepts it (Qt
    // keeps delivering to handlers only), and a TapHandler's passive grab
    // doesn't stop the TextEdit's drag-to-select.
    TapHandler { onTapped: root.editRequested() }
}
