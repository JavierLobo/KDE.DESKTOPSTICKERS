# Desktop Stickers - Quick Start

<p align="center">
  <a href="QUICKSTART-SP.md"><img alt="ES" src="https://img.shields.io/badge/lang-ES-red.svg"></a>
  <a href="QUICKSTART-IT.md"><img alt="IT" src="https://img.shields.io/badge/lang-IT-green.svg"></a>
  <a href="QUICKSTART-EN.md"><img alt="EN" src="https://img.shields.io/badge/lang-EN-blue.svg"></a>
  <a href="QUICKSTART-DE.md"><img alt="DE" src="https://img.shields.io/badge/lang-DE-orange.svg"></a>
  <a href="QUICKSTART-FR.md"><img alt="FR" src="https://img.shields.io/badge/lang-FR-9cf.svg"></a>
  <a href="QUICKSTART-RU.md"><img alt="RU" src="https://img.shields.io/badge/lang-RU-blueviolet.svg"></a>
  <a href="QUICKSTART-CN.md"><img alt="CN" src="https://img.shields.io/badge/lang-CN-yellow.svg"></a>
  <a href="QUICKSTART-JP.md"><img alt="JP" src="https://img.shields.io/badge/lang-JP-lightgrey.svg"></a>
</p>

## Installation

```bash
cd <repo-path>  # go to the directory where you cloned the repository
chmod +x scripts/install.sh
./scripts/install.sh
```

This builds the Qt6 binary (`build/desktop-stickers`), installs it to
`~/.local/bin/desktop-stickers`, and registers autostart in
`~/.config/autostart/io.github.javierlobo.desktopstickers.desktop`.

## First launch

The app will start automatically on your next Plasma session. To try it
right now without logging out:

```bash
~/.local/bin/desktop-stickers &
```

You should see an icon in the system tray ("Desktop Stickers") and, if
you already have stickers saved, their windows will appear at their last
real position (persisted via a per-sticker KWin rule — see
`QA_CHECKLIST.md`). Data lives under
`$XDG_DATA_HOME/desktop-stickers/stickers.json` (typically
`~/.local/share/desktop-stickers/`), not in a loose folder in your home
directory.

The UI language follows whatever is saved in Settings (Spanish by
default). To change it: tray icon right-click → **Options → Settings →
Languages**.

Stickers you closed with "✕" stay closed when the app starts again —
reopen them from the tray menu or the Stickers Panel.

## Create your first sticker

- Click the tray icon → "New sticker", or
- Click the "+" button on any existing sticker

## Hide and show

Right-click the tray icon → **Hide stickers** hides every visible sticker
at once; the same entry becomes **Show stickers** and brings them back in
place. It's temporary: if you restart the app, they appear again.

## Editing

Click inside a sticker to edit it in Markdown — the formatting toolbar
(bold, italic, underline, undo, headings, lists, links, tables, callouts, footnotes...)
appears above the text area.
Click outside to return to the rendered preview.

- **Select and copy in the preview:** drag over the text to select it and
  press Ctrl+C. A plain click (without dragging) enters edit mode.
- **Context menu:** while editing, right-click opens Undo, Redo, Cut,
  Copy, Paste, and Select all, without leaving edit mode.
- **Removing a style:** press its button again, or use **Tx** to clear all
  formatting from the selection.
- **Sub-lists:** Tab indents the line (or the selected lines) by 4 spaces
  and Shift+Tab undoes it. In the preview, sub-bullets show a dash (`-`)
  and nested numbered lists read `1.1`, `1.2.1`...
- **Underline:** **U** button or Ctrl+U; it writes `<u>text</u>`, since
  Markdown has no underline syntax of its own.

## Pin (all desktops) and resize

- 📍/📌 button in the header: toggles whether the sticker is visible on
  all virtual desktops (📌) or only on its own (📍). New stickers start
  unpinned by default (configurable in Settings).
- Drag any edge or corner to resize.

## Settings panel

Tray icon right-click → **Options → Settings** opens the panel, with
four sections:

- **Appearance**: default color for new stickers (random, system accent,
  or fixed), font preference list, and font size
- **Behavior**: default Markdown toolbar visibility, whether stickers show
  in the task bar, delete confirmation, and tray left-click action (Panel,
  new sticker or show/hide)
- **System**: autostart on/off, data path (with an "open folder"
  button), export/import backup
- **Languages**: UI language selector

The rest of the **Options** submenu has Help (documentation on GitHub),
Donate (support the developer), View license, and About.

## Stickers Panel

Tray icon left-click (or "Stickers Panel" in the menu) opens the full
list: search by text, sort by recent/alphabetical/color, click to open a
note, a context menu (open, rename, duplicate), and multi-select to
delete several at once.

## Sample data

⚠️ This script **overwrites** your `stickers.json` — if you already
have stickers created, they will be lost. Only use it on a fresh install,
or if you don't mind losing the current data.

```bash
chmod +x scripts/test-sticker.sh
./scripts/test-sticker.sh
```

Creates 3 sample stickers.

## Full verification

See `QA_CHECKLIST.md` for the manual checklist covering all
functionality.

## Troubleshooting

**The binary doesn't build:**
- Verify you have Qt6 (`Core`, `Gui`, `Qml`, `Quick`, `Widgets`, `DBus`) installed
- Check the output of `cmake -B build -S .` for the missing package

**A sticker doesn't appear on all desktops:**
- "All desktops" is a **per-sticker** opt-in via the header's pin button
  (📍/📌), not an app-wide rule — first check that the sticker in
  question has pin active (📌).
- If pin is active but the sticker still doesn't follow you across
  desktops, check that sticker's specific KWin rule:
  `kreadconfig6 --file kwinrulesrc --group desktopstickers-sticker-<id> --key desktopsrule`
  should return `2` (Force). If it returns `1` or is empty, the pin
  never got written — retry clicking 📌.
- Also check that the group is listed:
  `kreadconfig6 --file kwinrulesrc --group General --key rules` should
  include `desktopstickers-sticker-<id>`.
- If the values are correct but it's not applying live, force a reload:
  `qdbus6 org.kde.KWin /KWin org.kde.KWin.reconfigure`

**A sticker doesn't appear when the app starts:**
- If you closed it with "✕" (or Alt+F4), it stays closed on purpose: each
  sticker remembers whether it was open. Open it from the tray menu or
  the Stickers Panel and it will appear on later launches again.
- If you used **Hide stickers**, click **Show stickers** in the same
  menu.

**A new language I added to `src/i18n/` doesn't show up:**
- It needs exactly the same keys as `src/i18n/es.json` (including
  `Language.name` and `Language.flag`).
- You need to rebuild (`cmake --build build`) — the dictionary list is
  only re-detected at configure/build time, not when the already-installed
  app starts.

**Logs:**
```bash
journalctl --user -f
```
(the app is a standalone process, not part of plasmashell, so its
messages go to the user session log; running
`~/.local/bin/desktop-stickers` directly from a terminal to see its live
console output remains the most reliable option)
