.pragma library

// Pure text edits behind MarkdownToolbar.qml. Every function returns
// {start, end, replacement, selStart, selEnd}: replace [start, end) with
// `replacement`, then select [selStart, selEnd). Kept out of the QML so it
// can be tested under Node (test/markdownEdit.test.js).

var STYLES = {
    bold: { open: "**", close: "**", stars: 2 },
    italic: { open: "*", close: "*", stars: 1 },
    underline: { open: "<u>", close: "</u>", re: /<u>([\s\S]*?)<\/u>/g },
    strike: { open: "~~", close: "~~", re: /~~(.+?)~~/g },
    code: { open: "`", close: "`", re: /`([^`]+)`/g }
}

// A line's indentation and quote/list/task/heading markers: styles go after
// them, never around them.
var BLOCK_PREFIX_RE = /^\s*(>\s*)*(([-*+]|\d+[.)])\s+(\[[ xX]\]\s+)?|#{1,6}\s+)?/
var FENCE_RE = /^ {0,3}(```|~~~)/
var TABLE_DELIMITER_RE = /^\s*\|?[\s:-]*-[\s:|-]*$/
var WORD_RE = /[A-Za-z0-9\u00C0-\u024F\u0400-\u04FF]/

function lineBounds(text, start, end) {
    var lineStart = start > 0 ? text.lastIndexOf("\n", start - 1) + 1 : 0
    var lineEnd = text.indexOf("\n", end > start ? end - 1 : end)
    if (lineEnd === -1) lineEnd = text.length
    return { start: lineStart, end: lineEnd }
}

// Spans of one asterisk style (bold or italic) in a line. A run of three
// carries both; a run only opens before a non-space and only closes after one,
// which is what keeps a "* " list bullet out of it.
function starSpans(line, width) {
    var masked = line.replace(/`[^`]+`/g, function (m) { return "`" + new Array(m.length - 1).join(" ") + "`" })
    var runs = /\*+/g
    var stack = []
    var spans = []
    var m
    while ((m = runs.exec(masked)) !== null) {
        var at = m.index
        var left = m[0].length
        var canClose = at > 0 && !/\s/.test(masked[at - 1])
        var canOpen = at + left < masked.length && !/\s/.test(masked[at + left])
        while (canClose && left > 0 && stack.length > 0) {
            var opener = stack[stack.length - 1]
            var use = Math.min(opener.len, left, 3)
            opener.len -= use
            var openStart = opener.at + opener.len
            var has = width === 2 ? use >= 2 : use % 2 === 1
            if (has) spans.push({ oStart: openStart, oEnd: openStart + use, cStart: at, cEnd: at + use })
            if (opener.len === 0) stack.pop()
            at += use
            left -= use
        }
        if (canOpen && left > 0) stack.push({ at: at, len: left })
    }
    return spans
}

// The "_x_" / "__x__" spellings of italic and bold. Underscores inside a word
// (snake_case) are not emphasis.
function underscoreSpans(line, width) {
    var word = WORD_RE.source.slice(1, -1) + "_"
    var mark = width === 2 ? "__" : "_"
    var re = new RegExp("(^|[^" + word + "])" + mark + "(?![_\\s])(.*?[^_\\s])" + mark + "(?![" + word + "])", "g")
    var masked = line.replace(/`[^`]+`/g, function (m) { return "`" + new Array(m.length - 1).join(" ") + "`" })
    var spans = []
    var m
    while ((m = re.exec(masked)) !== null) {
        var at = m.index + m[1].length
        var close = at + width + m[2].length
        spans.push({ oStart: at, oEnd: at + width, cStart: close, cEnd: close + width })
    }
    return spans
}

// Spans of `style` within [from, to) of text, in absolute offsets. `marks` are
// the two marker ranges to delete in order to remove the style from a span.
function findSpans(text, from, to, style) {
    var def = STYLES[style]
    var line = text.substring(from, to)
    var spans = []
    if (def.stars) {
        starSpans(line, def.stars).concat(underscoreSpans(line, def.stars)).forEach(function (s) {
            spans.push({
                start: from + s.oStart, innerStart: from + s.oEnd,
                innerEnd: from + s.cStart, end: from + s.cEnd,
                marks: [[from + s.oEnd - def.stars, from + s.oEnd], [from + s.cStart, from + s.cStart + def.stars]]
            })
        })
        return spans
    }
    var re = new RegExp(def.re.source, "g")
    var m
    while ((m = re.exec(line)) !== null) {
        var start = from + m.index
        var end = start + m[0].length
        spans.push({
            start: start, innerStart: start + def.open.length, innerEnd: end - def.close.length, end: end,
            marks: [[start, start + def.open.length], [end - def.close.length, end]]
        })
    }
    return spans
}

// Deletes the given [from, to) ranges. Returns the new text and a function
// that maps an old offset to its new one.
function removeRanges(text, ranges) {
    var sorted = ranges.slice().sort(function (a, b) { return a[0] - b[0] })
    var out = ""
    var last = 0
    sorted.forEach(function (r) {
        if (r[0] >= last) out += text.substring(last, r[0])
        last = Math.max(last, r[1])
    })
    out += text.substring(last)
    function map(pos) {
        var removed = 0
        var covered = 0
        sorted.forEach(function (r) {
            var from = Math.max(r[0], covered)
            if (pos > from) removed += Math.max(0, Math.min(pos, r[1]) - from)
            covered = Math.max(covered, r[1])
        })
        return pos - removed
    }
    return { text: out, map: map }
}

// Turns "delete these ranges, then select this" into the edit format,
// replacing only the lines in [from, to).
function editFrom(text, from, to, ranges, selStart, selEnd, open, close) {
    var r = removeRanges(text, ranges)
    var block = r.text.substring(from, r.map(to))
    var a = r.map(selStart) - from
    var b = r.map(selEnd) - from
    if (open !== undefined) {
        block = block.substring(0, a) + open + block.substring(a, b) + close + block.substring(b)
        a += open.length
        b += open.length
    }
    return { start: from, end: to, replacement: block, selStart: from + a, selEnd: from + b }
}

function starCount(text, pos, step) {
    var n = 0
    for (var i = step < 0 ? pos - 1 : pos; text[i] === "*"; i += step) n++
    return n
}

// The stretches of the selection that can take a style: one per line, or per
// table cell, after its block markers. Code fences, their contents, table
// delimiter rows and blank stretches take none.
function segmentsOf(text, selStart, selEnd) {
    var segments = []
    var fenced = false
    var at = 0
    text.split("\n").forEach(function (line) {
        var lineStart = at
        at += line.length + 1
        if (FENCE_RE.test(line)) {
            fenced = !fenced
            return
        }
        if (fenced || lineStart + line.length < selStart || lineStart >= selEnd) return
        if (line.indexOf("|") !== -1 && TABLE_DELIMITER_RE.test(line)) return

        var parts = []
        if (/^\s*\|/.test(line)) {
            var cell = /((?:\\.|[^|\\])*)(\||$)/g
            var m
            while ((m = cell.exec(line)) !== null && m[0] !== "") {
                parts.push([m.index, m.index + m[1].length])
            }
        } else {
            parts.push([BLOCK_PREFIX_RE.exec(line)[0].length, line.length])
        }
        parts.forEach(function (p) {
            var a = Math.max(selStart, lineStart + p[0])
            var b = Math.min(selEnd, lineStart + p[1])
            while (a < b && /\s/.test(text[a])) a++
            while (b > a && /\s/.test(text[b - 1])) b--
            if (a < b) segments.push([a, b])
        })
    })
    return segments
}

// The span that already gives [start, end] the style, if any.
function enclosing(spans, start, end) {
    for (var i = 0; i < spans.length; i++) {
        var s = spans[i]
        var inside = start === end ? (start > s.start && start < s.end) : (start >= s.start && end <= s.end)
        if (inside) return s
    }
    return null
}

// Adds or removes `style` on one segment (or at the cursor, start === end).
function toggleSegment(text, start, end, style) {
    var def = STYLES[style]
    var line = lineBounds(text, start, end)
    var spans = findSpans(text, line.start, line.end, style)

    var existing = enclosing(spans, start, end)
    if (existing) {
        return editFrom(text, line.start, line.end, existing.marks, existing.innerStart, existing.innerEnd)
    }

    // Wrap, swallowing any same-style span the selection touches.
    var ranges = []
    spans.forEach(function (s) {
        if (start < s.end && end > s.start) {
            start = Math.min(start, s.innerStart)
            end = Math.max(end, s.innerEnd)
            ranges = ranges.concat(s.marks)
        }
    })

    var open = def.open
    var close = def.close
    if (def.stars && start < end) {
        // Never cross the other emphasis: take in all of a span cut in half.
        findSpans(text, line.start, line.end, style === "bold" ? "italic" : "bold").forEach(function (s) {
            var cutsStart = start > s.start && start < s.end && end > s.end
            var cutsEnd = end > s.start && end < s.end && start < s.start
            if (cutsStart) start = s.start
            if (cutsEnd) end = s.end
        })
        // Asterisks that would run into other asterisks are read wrongly by
        // the preview; underscores keep the two apart. They only work at word
        // boundaries, so the selection grows to whole words.
        var stripped = removeRanges(text, ranges)
        var a = stripped.map(start)
        var b = stripped.map(end)
        var touching = stripped.text[a] === "*" || stripped.text[b - 1] === "*"
            || (stripped.text[a - 1] === "*") !== (stripped.text[b] === "*")
        if (touching) {
            while (start > line.start && WORD_RE.test(text[start - 1])) start--
            while (end < line.end && WORD_RE.test(text[end])) end++
            open = close = def.stars === 2 ? "__" : "_"
        }
    }
    return editFrom(text, line.start, line.end, ranges, start, end, open, close)
}

function toggleInline(text, selStart, selEnd, style) {
    var def = STYLES[style]
    var start = selStart
    var end = selEnd
    while (start < end && /\s/.test(text[start])) start++
    while (end > start && /\s/.test(text[end - 1])) end--

    if (start === end) {
        start = selStart
        // Cursor between an empty pair ("**|**"): pressing again removes it.
        var empty
        if (def.stars) {
            var n = Math.min(starCount(text, start, -1), starCount(text, start, 1))
            empty = def.stars === 2 ? n >= 2 : n % 2 === 1
        } else {
            empty = text.substr(start - def.open.length, def.open.length) === def.open
                && text.substr(start, def.close.length) === def.close
        }
        if (empty) {
            return { start: start - def.open.length, end: start + def.close.length, replacement: "",
                     selStart: start - def.open.length, selEnd: start - def.open.length }
        }
        return toggleSegment(text, start, start, style)
    }

    var segments = segmentsOf(text, start, end)
    var has = segments.map(function (seg) {
        var line = lineBounds(text, seg[0], seg[1])
        return enclosing(findSpans(text, line.start, line.end, style), seg[0], seg[1]) !== null
    })
    // Remove only when every segment has the style; otherwise complete it.
    var removing = has.every(function (h) { return h })
    var targets = segments.filter(function (seg, i) { return removing || !has[i] })
    if (targets.length === 0) {
        return { start: selStart, end: selStart, replacement: "", selStart: selStart, selEnd: selEnd }
    }

    var bounds = lineBounds(text, start, end)
    var work = text
    var first = 0
    var last = 0
    var total = 0
    // Last to first, so the offsets still to be processed stay valid.
    for (var i = targets.length - 1; i >= 0; i--) {
        var edit = toggleSegment(work, targets[i][0], targets[i][1], style)
        var delta = edit.replacement.length - (edit.end - edit.start)
        work = work.substring(0, edit.start) + edit.replacement + work.substring(edit.end)
        first = edit.selStart
        last = i === targets.length - 1 ? edit.selEnd : last + delta
        total += delta
    }
    return { start: bounds.start, end: bounds.end, replacement: work.substring(bounds.start, bounds.end + total),
             selStart: first, selEnd: last }
}

function clearFormat(text, selStart, selEnd) {
    var bounds = lineBounds(text, selStart, selEnd)
    var ranges = []
    var lineStart = bounds.start
    text.substring(bounds.start, bounds.end).split("\n").forEach(function (l) {
        Object.keys(STYLES).forEach(function (style) {
            findSpans(text, lineStart, lineStart + l.length, style).forEach(function (s) {
                var hit = selStart === selEnd ? (selStart > s.start && selStart < s.end)
                                              : (selStart < s.end && selEnd > s.start)
                if (hit) ranges = ranges.concat(s.marks)
            })
        })
        lineStart += l.length + 1
    })
    return editFrom(text, bounds.start, bounds.end, ranges, selStart, selEnd)
}

function insertCallout(text, selStart, selEnd, type) {
    var bounds = lineBounds(text, selStart, selEnd)
    var header = "> [!" + type + "]"

    // Already inside a callout: only its type changes.
    var at = bounds.start
    while (text[at] === ">") {
        var headerEnd = text.indexOf("\n", at)
        if (headerEnd === -1) headerEnd = text.length
        if (/^>\s*\[!\w+\]\s*$/.test(text.substring(at, headerEnd))) {
            var cursor = at + header.length
            return { start: at, end: headerEnd, replacement: header, selStart: cursor, selEnd: cursor }
        }
        if (at === 0) break
        at = at > 1 ? text.lastIndexOf("\n", at - 2) + 1 : 0
    }

    var body = text.substring(bounds.start, bounds.end).split("\n").map(function (l) {
        return "> " + l.replace(/^>\s?/, "")
    }).join("\n")
    var previous = bounds.start > 0 ? text.substring(0, bounds.start - 1).split("\n").pop() : ""
    var block = (previous !== "" ? "\n" : "") + header + "\n" + body
    var end = bounds.start + block.length
    return { start: bounds.start, end: bounds.end, replacement: block, selStart: end, selEnd: end }
}

function insertFootnote(text, pos) {
    var used = {}
    var re = /\[\^(\d+)\]/g
    var m
    while ((m = re.exec(text)) !== null) used[parseInt(m[1], 10)] = true
    var n = 1
    while (used[n]) n++

    var ref = "[^" + n + "]"
    var body = (ref + text.substring(pos)).replace(/\n+$/, "")
    var lastLine = (text.substring(0, pos) + body).split("\n").pop()
    var replacement = body + (/^\[\^[^\]]+\]:/.test(lastLine) ? "\n" : "\n\n") + ref + ": "
    var cursor = pos + replacement.length
    return { start: pos, end: text.length, replacement: replacement, selStart: cursor, selEnd: cursor }
}
