# Sticky

Sticky notes for your Mac desktop, each with its own to-do list. Tick something off and you get confetti. That's basically it.

![macOS](https://img.shields.io/badge/macOS-14.0+-blue) ![Swift](https://img.shields.io/badge/Swift-5.9-orange) ![Licence](https://img.shields.io/badge/licence-MIT-green)

![Ticking off a task and getting confetti](docs/confetti.gif)

---

## Download

Grab **Sticky.zip** from the [latest release](https://github.com/harit-gillar/Sticky/releases/latest). Unzip it and drag **Sticky.app** into Applications.

> First launch: right-click → Open to get past Gatekeeper. The app isn't signed, so macOS will moan about it.

### Updating

From v1.3.0, Sticky checks GitHub for a new version once a day, and you can check yourself with **Sticky → Check for Updates…**. Click **Install and Relaunch** and it downloads the new version, swaps it in and reopens. Your notes stay where they are.

If you're on v1.2 or older, download v1.3.0 by hand once. On first launch it copies your notes and settings across, because 1.3.0 isn't sandboxed any more so that it can update itself. Your notes now live in `~/Library/Application Support/Sticky/stickies.json`.

---

## Features

![Three stickies on a desktop](docs/stickies.png)

### The basics
- As many floating stickies as you want, each with its own tasks and colour
- They stay exactly where you left them between launches
- Right-click anywhere on a sticky to open its settings
- Duplicate a sticky from its settings menu
- `⌘N` for a new sticky, `⇧⌘O` to lay them all out side by side
- The green button resizes a sticky to fit its tasks
- `⌥⇧S` to hide or show every sticky, from anywhere on your Mac

### Tasks
- `Enter` adds a task and drops you straight into the next one
- `⇧Enter` for a line break, for the longer to-dos
- `⌘Enter` or the checkbox to tick it off
- `Backspace` on an empty task deletes it
- Hold `⌥` over a task and its checkbox turns into a ×: click to delete
- Drag to reorder
- Optionally sink finished tasks to the bottom
- Long tasks wrap instead of getting cut off

### Minimise
Click the chevron next to the title and the sticky shrinks to a slim 36px bar. Click it again to bring it back.

### Confetti
Five styles:
- **Classic** — streaming rectangles, the original
- **Burst** — everything explodes out from one point
- **Stars** — little five-pointed stars
- **Emoji** — 🎉✨🌟💫 pop up, float, fade
- **Minimal** — a few big pieces drifting down, barely there

Every style responds to the Size, Amount, Gravity and Colour settings. Amount goes up to **MAX**, which is 3,000+ pieces. It will lag. That's the point.

### Sounds
Confetti, Yay, Yippie, Cat Laugh, Apple Pay, Rizz or Click Nice. Or import your own MP3, or switch sound off entirely.

### Per-sticky settings
Every sticky gets its own:
- Colour: four sets of six (Pastel, Classic, Paper and Earth), or pick any colour you like
- Sound
- Confetti style, size, amount, gravity, volume and colour
- Always on top toggle

---

## Control Sticky from other apps

Sticky has a `sticky://` URL scheme, so your launcher, scripts and other tools can add and change tasks:

- **Raycast**: type "Add Sticky Task", pick a sticky, type the task. Setup is in [`raycast-sticky`](raycast-sticky).
- **Alfred**: type `sticky buy milk` and pick which sticky it goes on. Type just `sticky`, pick a sticky, then pick a task to tick it off. Needs the Powerpack. Grab `Sticky.alfredworkflow` from the [latest release](https://github.com/harit-gillar/Sticky/releases/latest) and double-click it, or see [`alfred-sticky`](alfred-sticky).

Adding a task brings that sticky to the front. Ticking one off plays the sticky's sound (and confetti, if the sticky is on screen), the same as ticking it in the app.

### URL commands

Every command needs `stickyID`, the sticky's ID from `~/Library/Application Support/Sticky/stickies.json`. Commands that change a task name it with **either**:

- `itemID`: the task's ID (`taskID` works too), or
- `text`: the task's exact text, ignoring case and spaces at either end.

URL-encode the values (a space is `%20`).

| Command | Does | Extra |
| --- | --- | --- |
| `sticky://add?stickyID=…&text=…` | Adds a task and brings the sticky to the front | |
| `sticky://complete?stickyID=…&itemID=…` | Ticks a task off, with its sound and confetti | |
| `sticky://uncomplete?stickyID=…&itemID=…` | Unticks a task | |
| `sticky://delete?stickyID=…&itemID=…` | Deletes a task | |
| `sticky://edit?stickyID=…&itemID=…&newText=…` | Changes a task's text | `newText` |

When you use `text` and more than one task matches, `complete`, `delete` and `edit` act on the first open one. `delete` and `edit` fall back to the first ticked one if nothing open matches. `uncomplete` acts on the first ticked one.

For example:

```bash
open -g "sticky://complete?stickyID=0D0EE65C-2FE6-433C-8455-21488194296B&text=buy%20milk"
open -g "sticky://edit?stickyID=0D0EE65C-2FE6-433C-8455-21488194296B&text=buy%20milk&newText=buy%20oat%20milk"
```

Changes go through Sticky the same way a click does, so they're saved and show up straight away. Apart from `add`, the commands work quietly with Sticky in the background: nothing comes to the front, and `open -g` keeps it that way. If Sticky isn't running, the link opens it. A link that doesn't make sense (unknown command, wrong ID, no matching task, empty text) is ignored.

### Zapier
Paste a webhook URL into Settings → Zapier Integration and every ticked-off task gets sent there, so it can carry on to Notion, Slack, Google Sheets, Todoist or wherever.

---

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| `⌘N` | New sticky |
| `⇧⌘O` | Open all stickies side by side |
| `⌥⇧S` | Show / hide all stickies |
| `Enter` | New task |
| `⇧Enter` | Line break inside a task |
| `⌘Enter` | Tick a task off |
| `Backspace` | Delete an empty task |
| `⌥` click a checkbox | Delete a task |
| `⌘Q` | Quit |

---

## Building from source

You'll need Xcode 15+ and macOS 14+. There are no third-party dependencies.

```bash
git clone https://github.com/harit-gillar/Sticky.git
cd Sticky
open Sticky.xcodeproj
```

Hit `⌘R` to build and run, and `⌘U` to run the tests (or `xcodebuild test -scheme Sticky`).

Debug builds run as **Sticky Dev**, a separate app beside your real Sticky. It has its own notes folder (`~/Library/Application Support/Sticky Dev`), its own settings, `sticky-dev://` links and `⌃⌥⇧S` to show or hide its stickies, so trying things out never touches your real notes. To point any build at another folder, launch it with `-StickyDataDirectory /some/folder`.

Sticky logs what it's doing (windows opening and closing, saves, update checks). Watch it with:

```bash
log stream --level info --predicate 'subsystem == "com.stickytodos.app"'
```

There's also an early iPhone version in the project, and CloudKit sync code switched off behind a flag. Neither is finished, so don't expect much from them yet.

---

## Tech

Swift + SwiftUI, SpriteKit for the confetti, AVFoundation for the sounds, and plain JSON on disk (written atomically) for your notes. Updates come straight from GitHub Releases, with no update framework.

---

## Licence

MIT. Do what you like with it.
