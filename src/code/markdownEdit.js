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

// A leading list/task/heading/quote marker: styles go after it, not around it.
var BLOCK_PREFIX_RE = /^(\s*([-*+]|\d+\.)\s+(\[[ xX]\]\s+)?|#{1,6}\s+|>\s*)/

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

// Spans of `style` within [from, to) of text, in absolute offsets. `marks` are
// the two marker ranges to delete in order to remove the style from a span.
function findSpans(text, from, to, style) {
    var def = STYLES[style]
    var line = text.substring(from, to)
    var spans = []
    if (def.stars) {
        starSpans(line, def.stars).forEach(function (s) {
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

function toggleInline(text, selStart, selEnd, style) {
    var def = STYLES[style]
    var start = selStart
    var end = selEnd
    while (start < end && /\s/.test(text[start])) start++
    while (end > start && /\s/.test(text[end - 1])) end--
    if (start === end) start = end = selStart

    // Cursor between an empty pair ("**|**"): pressing again removes it.
    if (start === end) {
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
    }

    var line = lineBounds(text, start, end)
    if (start === line.start && end > start) {
        var prefix = BLOCK_PREFIX_RE.exec(text.substring(start, end))
        if (prefix && prefix[0].length < end - start) start += prefix[0].length
    }
    var spans = findSpans(text, line.start, line.end, style)

    // Inside a span that already has the style: remove that span's markers.
    for (var i = 0; i < spans.length; i++) {
        var s = spans[i]
        var inside = start === end ? (start > s.start && start < s.end) : (start >= s.start && end <= s.end)
        if (inside) {
            return editFrom(text, line.start, line.end, s.marks, s.innerStart, s.innerEnd)
        }
    }

    // Otherwise wrap, swallowing any same-style span the selection touches.
    var ranges = []
    spans.forEach(function (s) {
        if (start < s.end && end > s.start) {
            start = Math.min(start, s.innerStart)
            end = Math.max(end, s.innerEnd)
            ranges = ranges.concat(s.marks)
        }
    })
    return editFrom(text, line.start, line.end, ranges, start, end, def.open, def.close)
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
