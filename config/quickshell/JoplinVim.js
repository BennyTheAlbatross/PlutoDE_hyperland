.pragma library

function lineStart(text, position) { return position <= 0 ? 0 : text.lastIndexOf("\n", position - 1) + 1 }
function lineEnd(text, position) { const end = text.indexOf("\n", position); return end < 0 ? text.length : end }
function wordForward(text, position) {
    let next = position
    while (next < text.length && !/\s/.test(text[next])) ++next
    while (next < text.length && /\s/.test(text[next])) ++next
    return next
}
function wordBackward(text, position) {
    let next = Math.max(0, position - 1)
    while (next > 0 && /\s/.test(text[next])) --next
    while (next > 0 && !/\s/.test(text[next - 1])) --next
    return next
}
