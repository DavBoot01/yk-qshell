# yk-qshell — architecture

This document describes how yk-qshell is built: the processes it runs as, the layers of the QML shell and
the rules between them, how data reaches the screen, how panels are opened and closed, and what each part
of the tree holds. The README says what the shell does for a person and how to run it; this says how it is
made and where a change goes.

Contents

1. [The whole](#1-the-whole)
2. [The repository](#2-the-repository)
3. [The layers](#3-the-layers)
4. [From a Plugin to the screen: Yoke, StreamJoin, the services](#4-from-a-plugin-to-the-screen)
5. [The services](#5-the-services)
6. [The windows: main containers and shell.qml](#6-the-windows)
7. [Panels: PanelManager, pages, managers, bubbles](#7-panels)
8. [The bar](#8-the-bar)
9. [The modules](#9-the-modules)
10. [Containers and widgets](#10-containers-and-widgets)
11. [IPC](#11-ipc)
12. [Themes](#12-themes)
13. [Translations](#13-translations)
14. [What the shell keeps on disk](#14-what-the-shell-keeps-on-disk)
15. [Tooling](#15-tooling)
16. [Recipes](#16-recipes)
17. [Open points](#17-open-points)

---

## 1. The whole

yk-qshell is two things that run side by side:

- **the shell** — a Quickshell configuration (`shell/`), QML only, drawing the bar, the panels, the
  pop-ups, the wallpaper, the lock; it reads nothing of the system by itself;
- **the application** — a Yoke application (`app/`), made with `yoke-compose`: a set of Plugins, each a
  *unit* run by `yoke-core`, which read and drive the system (PipeWire, NetworkManager, BlueZ, UPower,
  logind, CUPS, MPRIS, Hyprland and hyprland-vdm, …).

They meet on one *channel*, `shell`: a local socket the Core opens for the instance, to which the shell
attaches through the QML binding of `yoke-sdk-cpp` (`import Yoke.Interface`).

```
 ┌──────────────┐  wlr-layer-shell, hyprland IPC,       ┌────────────────────────────────────────┐
 │   Hyprland   │◄────── ext-session-lock, screencopy ──►│  Quickshell  (shell/)                   │
 └──────────────┘                                        │                                        │
                                                         │  main_containers  ─ windows             │
   qs ipc call <target> <fn> ───────────────────────────►│  modules          ─ subjects            │
                                                         │  containers, widgets                   │
                                                         │  services  ─ state, actions             │
                                                         │     └─ Yoke.qml: one Attachment         │
                                                         └──────────────────┬─────────────────────┘
                                                                            │ channel "shell"
                                                                            │ (questions, commands,
                                                                            │  streams, occurrences)
                                                         ┌──────────────────▼─────────────────────┐
                                                         │  yoke-core — instance "yk-qshell"       │
                                                         │   units: audio, network, bluetooth,     │
                                                         │   power, session, display, storage, …   │
                                                         └────────────────────────────────────────┘
```

What a Plugin offers, the shell uses in four shapes:

| Shape | What it is | How the shell uses it |
| --- | --- | --- |
| question | asked, answered once | `Yoke.link.ask(unit, type, payload, …)`; the present state of a stream |
| command | asked to do something; acknowledged, then done or failed | `Yoke.link.command(unit, type, payload, ack => …, refusal => …)` |
| stream | values as they change, each with a sequence | `StreamJoin`, joined to the present without a gap |
| occurrence | something that happened (a track began, a printer needs a hand) | a `Delivery`; mostly toasts |

Everything the shell shows comes from a unit, except what Quickshell gives directly: the tray
(`SystemTray`), the applications (`DesktopEntries`), the time, idleness (`ext-idle-notify`), the lock
surface and PAM.

## 2. The repository

| Path | What |
| --- | --- |
| `app/yoke.yaml` | The application: its units (each a Plugin, its executable, arguments and digest), the channel `shell` |
| `app/plugins.yaml` | Where each Plugin comes from: repository, tag, commit, digest, when it was taken |
| `app/manifests/` | Each Plugin's Manifest: what it may ask the system for; granted at install |
| `app/components/` | The Plugins' executables, built by `run.sh` from their tags; not committed |
| `shell/` | The Quickshell configuration, the module `qs` |
| `shell/shell.qml` | The root: mounts every window and every IPC handler, initialises the services |
| `shell/GlobalStates.qml` | `qs.GlobalStates`: the bar shown or dismissed, the Super key held |
| `shell/main_containers/` | Layer: the windows |
| `shell/modules/<subject>/` | Layer: one folder per subject |
| `shell/containers/` | Layer: what holds widgets in a window, and the bases of managers and bubbles |
| `shell/widgets/` | Layer: basic controls |
| `shell/services/` | Layer: state and actions; the attachment to Yoke |
| `shell/themes/` | Layer: the visual values; the theme files (`*.json`) |
| `shell/functions/` | Layer: helpers (`AssetUtils`) |
| `shell/translations/` | The dictionaries (`it_IT.json`, …) |
| `shell/assets/` | Distribution logos, the emoji names |
| `scripts/run.sh` | Builds the Plugins, installs the instance `yk-qshell`, grants, starts it and the shell |
| `scripts/lint.sh` | qmllint over the shell as Quickshell loads it, then `layers.py` |
| `scripts/layers.py` | The layer rules (§3) |
| `scripts/i18n.py` | The dictionaries against the QML |

Every folder of `shell/` is a QML module with its `qmldir`: `qs.services`, `qs.widgets`,
`qs.modules.audio`, … A file is reached by its module's import, never by a relative path.

## 3. The layers

The shell is built in layers. Each imports its own and those below it, never one above.

```
  main_containers   the windows: where, input and focus, opening and closing
        │
     modules        a subject's views and controls, its IPC; does not know where it is shown
        │
    containers      what holds widgets in a window; the bases of a manager and of a bubble
        │
     widgets        basic controls, given their values
        │
  ───────────────────────────────────────────────
     services       state and actions, nothing drawn
     themes         visual values
     functions      helpers
```

| Layer | Folder | Imports | Services it may use |
| --- | --- | --- | --- |
| main containers | `main_containers/` | everything below; `qs` | all |
| modules | `modules/<subject>/` | modules, containers, widgets, services, themes, functions | all but `PanelManager` |
| containers | `containers/` | containers, widgets, services, themes, functions | `Translation`, `PanelManager` |
| widgets | `widgets/` | widgets, services, themes, functions | `Translation` |
| services | `services/` | services, themes, functions | — |
| themes | `themes/` | themes, functions | — |
| functions | `functions/` | functions | — |

`shell.qml`, the root, may import anything.

The rules beyond imports:

- **A window is a main container's.** A file that creates a `PanelWindow`, `PopupWindow`,
  `FloatingWindow` or `WlSessionLockSurface`, or whose root object is built on such a file, lives in
  `main_containers/`. A module that needs a whole screen offers a `view` (a `Component`) and a main
  container makes the window (`EveryScreen`, `ScreenOverlay`, `SessionLock`, `PopupStack`).
- **A module does not know where it is shown.** It names what it opens — a page (`"audio"`) or a manager
  (`WeatherMenu`) — never a panel. It never touches `PanelManager`: a view that has done its work emits
  `done()`, a page is told whether it is in sight through `shown` (§7).
- **A module is named after its subject**, never after a place (`bar`, `center`, `rightpanel`, `osd`…) or
  a layer's name (`containers`, `widgets`).
- **A widget holds no subject.** It is given its values and reads no service but `Translation`. A file
  named after a module (`AudioWidget` beside `modules/audio`) or called `*Widget` / `*Indicator` is a
  module's view and lives in the module.
- **A service draws nothing and knows no panel.** What a service must know about the screen (a page open,
  a manager shown) it is told by the view (§4.4).

`scripts/layers.py` checks every rule above but the last; `scripts/lint.sh` runs it after qmllint.

## 4. From a Plugin to the screen

### 4.1 `Yoke.qml` — the attachment

`services/Yoke.qml` is the shell's only attachment to its application: an `Attachment` on the channel
`shell` of the instance `YOKE_INSTANCE` names (`run.sh` sets it).

- `Yoke.link` — the `Attachment`, through which questions and commands go, and which `Delivery` and
  `StreamJoin` open their streams on.
- `Yoke.attached` — whether the channel is up. When the Core ends the attachment (a restart, an update),
  the binding attaches again once the socket is back; every service learns the present again then.
- `Yoke.unitRestarted(unit)` — a unit restarted alone (a crash, a Plugin updated): the Core stopped its
  streams while the attachment held. Emitted half a second after the unit runs again, so the services
  reading it start their streams again.
- `Yoke.json(bytes)` — a payload as JSON, or null (said once in the log).

### 4.2 `StreamJoin` — a stream without a gap

A stream says what changes; a question says what is. `StreamJoin` joins the two so that nothing is lost
and nothing is told twice:

1. opens the delivery of the stream, and starts the stream;
2. only then asks the question that states the present, with its sequence;
3. holds the frames arriving meanwhile, drops those at or below the present's sequence;
4. hands every value on, the present first, through `value(v)`, in the order the unit counted them.

It joins again on every attachment, when the unit restarts, and when the delivery ends (every second until
the unit takes it). `wanted` stops and starts the stream: a stream shown only in a panel flows only while
the panel is open. A change of `wanted` is followed once it settles, so a flip and back in one turn of the
event loop (a panel handing over to another) changes nothing, and a stop and a start never cross.

```qml
StreamJoin {
    unit: "power"; stream: "power.status"
    wanted: root._wanted
    onValue: v => root._apply(v)
}
```

A stream with no sequence is handed on frame by frame; one with no question (a meter, stale by the next
sample) sets `question: ""`.

### 4.3 A service

A service is a singleton of `qs.services`. The common shape:

```
Singleton {
    readonly property string unit: "…"
    // state, read-only to everyone else
    // initialize(): touched by shell.qml at start; idempotent
    StreamJoin { … onValue: … }              // the present, then every change
    function doSomething(…) {                // a command
        Yoke.link.command(root.unit, "x.y", JSON.stringify(payload), ack => …, refusal => …)
    }
    Delivery { … }                           // occurrences, where the unit has some
}
```

A command is acknowledged first (`OUTCOME_ACCEPTED`), then done or failed; a refusal (the gate, a bad
payload) comes back apart. Services keep `busy`, `lastError`, `lastDone` or the like where a view shows
them.

`shell.qml` calls every service's `initialize()` in its `Component.onCompleted`: singletons are made on
first use, and this makes the start eager and the list of services visible in one place.

### 4.4 A service told what is shown

Some streams flow only while someone looks: a device list, a scan, the mixer's meters. A service does not
look at the panels to know it; the views tell it, with a `Binding` on a plain property of the service,
held while they are shown:

```qml
// in a page (AudioPanel), told `shown` by PageStack
Binding {
    target: AudioService; property: "pageShown"; value: true
    when: root.shown; restoreMode: Binding.RestoreBindingOrValue
}
// in a manager (Mixer, a CenterMenu)
Binding { target: AudioService; property: "mixerShown"; value: true; when: root.opened; … }
```

| Service | Told by |
| --- | --- |
| `AudioService.pageShown`, `.mixerShown` | `AudioPanel`; `Mixer` |
| `WiFiService.pageShown` | `WiFiPanel` |
| `NetworkSettings.wifiPageShown`, `.managerOpen` | `WiFiPanel`; `NetworkMenu` |
| `BluetoothService.pageShown`, `.managerShown` | `BluetoothPanel`; `BluetoothManager` |
| `Battery.pageShown` | `PowerPanel` |
| `ProcessesService.wanted` | `ProcessesPanel`, while it exists |
| `CameraService.want(on)` | the camera's views, counted |

## 5. The services

| Service | Unit(s) | What |
| --- | --- | --- |
| `Yoke` | — | The attachment (§4.1) |
| `StreamJoin` | — | A stream joined to its present (§4.2); not a singleton |
| `PanelManager` | — | Which panel is open, with what, on which screen; the pages' registry (§7) |
| `Screens` | — | The screen Hyprland has focused |
| `Translation` | — | The dictionaries, `tr()` (§13) |
| `DateTime` | — | The time and the date, as properties |
| `BarConfig` | — | The bar's layout, in `bar.json` (§8) |
| `Appearance` | — | How the shell lays out what it shows (the workspaces per row, the shell's scale on each monitor), in `appearance.json` |
| `AppLauncher` | — | The applications (`DesktopEntries`), favourites and use, in `launcher.json` |
| `TrayService` | — | Quickshell's `SystemTray` |
| `LockService` | `session` | The lock the shell draws; the password, checked by PAM |
| `IdleService` | — | Idleness in steps (dim, lock, screens off, suspend), `idle.json` |
| `SystemInfo` | `system-info` | What the host is |
| `SystemStats` | `hw-monitor` | CPU, memory, pressure, and five minutes of their history |
| `Sensors` | `sensors` | The hardware sensors, by level |
| `Network` | `network` | The connection and its traffic |
| `NetworkSettings` | `network` | The network manager's whole: devices, profiles, VPN, hotspot |
| `WiFiService` | `network` | The networks in range, joining |
| `BluetoothService` | `bluetooth` | Adapter, devices, pairing, file transfers |
| `AudioService` | `audio` | Outputs, inputs, cards, applications, levels |
| `Battery` | `power` | The battery, its history, the power profile |
| `Brightness` | `brightness` | The screen's and the keyboard's lights |
| `SessionService` | `session` | The session's end, suspend, keep-awake |
| `DisplayService` | `display` | Monitors, their power, the night light |
| `KeyboardService` | `keyboard` | The layouts |
| `VirtualDesktops` | `desktops` | hyprland-vdm's desktops, scratchpads, profiles, layouts |
| `DesktopWindows` | `desktops` | The windows of each desktop, for the overview |
| `Notifications` | `notifications` | The notification server's list, do-not-disturb |
| `Calendar` | `calendar` | The person's calendars, by day |
| `ClipboardService` | `clipboard` | The clipboard's history |
| `StorageService` | `storage` | Drives, volumes, mounting, formatting, disk traffic |
| `ProcessesService` | `processes` | The processes, the summary |
| `HealthService` | `services`, `logs` | systemd units and the journal |
| `ContainersService` | `containers` | Docker's or Podman's containers and images |
| `CameraService` | `camera` | Cameras, controls, profiles, the preview, stills and recordings |
| `MediaService` | `media` | MPRIS players |
| `ScreenService` | `screen` | Stills and recordings of the screen |
| `UpdatesService` | `updates` | Packages waiting, the distribution's news, a reboot wanted |
| `WeatherService` | `weather` | Now, 24 hours, 7 days, at a place |
| `PrintersService` | `printers` | CUPS printers and jobs |
| `Files` | `files` | Places and file search, for the file picker and the launcher |

## 6. The windows

Every window is in `main_containers/`, and `shell.qml` makes each once:

```qml
ShellRoot {
    Scope {
        Bar {}                 // the bar on every monitor, its gadgets, its IPC
        CenterDropdown {}      // below the bar's centre: pages system, sensors, network
        SidePanelRight {}      // below the bar's right: pages audio, wifi, bluetooth, clock, power
        CenterOverlay {}       // the middle of the screen: the launcher, the settings and the other managers
        Settings {}            // which managers are sections of the settings; the settings' IPC
        BubblePanel {}         // the speech bubble
        PopupStack { name: "notifications"; … NotificationPopups {} }
        PopupStack { name: "bluetooth-files"; … TransferPopups {} }
        PopupStack { name: "toasts"; … Toasts {} }
        EveryScreen { name: "wallpaper"; layer: WlrLayer.Background; content: Wallpapers.view }
        EveryScreen { name: "desktops"; fill: false; content: DesktopOverlay.view }
        ScreenOverlay { name: "overview"; screen: Overview.screen; content: Overview.view }
        ScreenOverlay { name: "screen-editor"; content: ScreenEditor.view }
        SessionLock { content: Component { LockView {} } }
        ThemeIpc {}  DesktopsIpc {}  MixerIpc {}  …   // one line per module's IPC
        IpcHandler { target: "superDown"; … }
    }
    Component.onCompleted: { Translation.initialize(); … }   // every service
}
```

| Main container | Window | What it holds |
| --- | --- | --- |
| `BarContainer` | a `PanelWindow` per screen, at the top | Three tabs (`BarTab`), each with its pill (`BarPill`); auto-hide; dismissed by `GlobalStates.barOpen` |
| `Bar` | (on `BarContainer`) | The gadgets' catalogue, the three zones, the IPC `bar`, `launcher`, `panels` |
| `BarZone` | — | One zone's gadgets, as `BarConfig` lays them out; the "…" when room runs out |
| `BarOverflow` | — (a `BubbleMenu`) | The gadgets behind a zone's "…" |
| `OverlayPanel` | a full-screen `PanelWindow` | The base of every panel: placement, size, open/close animation, dim, Esc and click-outside close |
| `CenterDropdown` | `OverlayPanel` | A `Carousel` of the pages `system`, `sensors`, `network` |
| `SidePanelRight` | `OverlayPanel` | A `PageStack` of the pages `audio`, `wifi`, `bluetooth`, `clock`, `power`, `control`; fits the page's height |
| `CenterOverlay` | `OverlayPanel` | Whatever `PanelManager.activeContent` is: the launcher, the settings, the managers |
| `Settings` | `Scope` | Registers the managers that are sections of the settings, in order; IPC `settings` |
| `BubblePanel` | a `PopupWindow` | The speech bubble, pointing at `PanelManager.bubbleAnchor` |
| `PopupStack` | a `PanelWindow` on the focused monitor | A module's stack of pop-ups, at an edge |
| `EveryScreen` | a `PanelWindow` per screen, no input | What a module draws on each monitor |
| `ScreenOverlay` | a `PanelWindow` over one monitor | What a module draws over everything, used in place |
| `SessionLock` | `WlSessionLock`, a surface per monitor | The lock (`LockView`) |

A bar never changes shape: everything it opens is a window of its own. A panel may grow and reshape, by
itself.

## 7. Panels

### 7.1 `PanelManager`

One panel is open at a time. `PanelManager` holds which, with what, where:

| Property | |
| --- | --- |
| `activePanelId` | `"center-dropdown"`, `"side-right"`, `"center-overlay"`, `"bubble"`, or `""` |
| `activeContentId` | the page or the manager shown: `"audio"`, `"weather"`, … |
| `activeContent` | the `Component` to show, for a panel with no content of its own |
| `activeScreen` | the `ShellScreen` it opens on |
| `bubbleAnchor`, `bubbleWidth` | what the bubble points at, its body's width |
| `pageOwners` | page → panel, as the panels register their pages |
| `backPage` | the page a page was opened from (`drill`), which `back()` returns to; `""` otherwise |

| Function | |
| --- | --- |
| `open(panelId, contentId, content, screen)`, `close()`, `toggle(…)` | the primitives; same panel and content toggles closed, same panel and another content switches |
| `isOpen(panelId, contentId)` | |
| `registerPages(panelId, pages)` | a panel says which pages it holds |
| `togglePage(page, screen)`, `isPageOpen(page)`, `panelOf(page)` | a page opened by its name alone |
| `drill(page)`, `back()` | a page opened from another of its panel's, and back to it |
| `openBubble(contentId, content, anchor, width)` | the bubble |
| `focusedScreen()` | `Screens.focused()` |

Only main containers and containers call it.

### 7.2 Three ways to be shown

**A page** of a panel that holds pages of its own. The panel (`SidePanelRight`, `CenterDropdown`) gives
`OverlayPanel` its `content` — a `PageStack` or a `Carousel` — and lists its pages:

```qml
readonly property var pages: [
    { id: "audio", component: side._audio },
    …
]
Component.onCompleted: PanelManager.registerPages(side.panelId, side.pages.map(p => p.id))
content: Component { PageStack { panelId: "side-right"; pages: side.pages } }
```

Whoever opens a page names it alone: `PanelManager.togglePage("audio", screen)`. Page ids are unique
across panels.

- `PageStack` makes every page at once (each keeps its state between openings), shows the one
  `activeContentId` names, and exposes the shown page's `preferredHeight`, which the panel fits.
- `Carousel` pages horizontally, loading a page and its neighbours on demand, with dots and drag.

Both tell a page whether it is in sight — `shown`, where the page declares it — and close the panel on a
page's `done()`.

**A manager** in the middle of the screen. A module's singleton built on `CenterMenu`:

```qml
pragma Singleton
CenterMenu {
    contentId: "printers"
    content: Component { PrintersPanel {} }
    view: "printers"            // for a manager with views
}
```

`open(screen, view, detail)`, `toggle(screen)`, `close()`, `opened`, `focusedScreen()`; `opening(view,
detail)` is emitted before the panel is asked for, for a manager that sets something up. The launcher is
a `CenterMenu` whose `view` is its face (`"favorites"`, `"apps"`), each its own `contentId`.

**The settings.** A manager that sets things up also names its `section`, `sectionTitle`, `sectionGlyph`
and `sectionGroup` (`"connections"`, `"devices"`, `"system"`, `"appearance"`). It is then not a panel of its
own: `open()` shows the settings (`SettingsPanel`, contentId `"settings"`) on its section, beside the others
in a column, and `opened` tells whether its section is the one shown. Its callers do not change.
`main_containers/Settings` lists the sections in their order (`PanelManager.registerSections`) and holds the
IPC; `PanelManager.openSettings(section, screen)` opens them on a section, or the last shown with `""`.
Today: network, bluetooth, display, sound (`Mixer`), printers, power, updates, health, containers, appearance,
bar. The
launcher, the clipboard, the camera, storage, processes, the weather and the session menu stay their own.

**A bubble** pointing at an item. A module's singleton built on `BubbleMenu`:

```qml
pragma Singleton
BubbleMenu {
    contentId: "storage"
    bodyWidth: 400
    content: Component { Column { width: parent.width; … } }
}
// StorageBubble.show(chip)
```

The content is made each time the bubble opens and let go once it closed: what must outlive it lives in
the singleton.

### 7.3 A view's side

A view knows nothing of the panel it is in:

- **`signal done()`** — the work is done (an application launched, a still taken, Lock pressed). Whoever
  holds it — `OverlayPanel`'s loader, `PageStack`, `Carousel` — closes the panel.
- **`signal opened(page)`** — on a page: another of its panel's, asked for; `PageStack` shows it, with a line back (`PanelManager.drill`).
- **`property bool shown`** — on a page: told by `PageStack` while the page is the one in sight and the
  panel open. Used to start a stream (§4.4), to fetch history (`PowerPanel`), to give way to a list
  (`NotificationList` → `NotificationView.listShown` → `NotificationPopups`).
- **`preferredHeight`** (and `preferredWidth` for managers) — the size it would like; the panel fits it
  within its bounds.

`OverlayPanel` keeps the last content through the close animation, so a panel never empties as it goes.

## 8. The bar

```
BarContainer (main_containers)      three BarTabs per screen: left, centre, right
 └ BarPill (containers)             the zone's frame
    └ BarZone (main_containers)     BarConfig's layout for the zone; gives way to "…" (BarOverflow)
       └ <Subject>Gadget (module)   a BarChip with the module's compact view
          └ BarChip (containers)    the chip: highlight, click → page or menu, right click, hover
             └ e.g. AudioWidget     the compact view, given its values
```

**Gadgets.** Each is its module's: `AudioGadget` in `modules/audio`, `SystemGadget` in `modules/system`, … A
gadget is a `BarChip` that says what a click opens:

```qml
BarChip { page: "audio";  content: Component { AudioWidget { … } } }   // a page
BarChip { menu: WeatherMenu; content: Component { GlyphLabel { … } } } // a manager
BarChip { takesClick: true; onClicked: MediaBubble.open(this) … }      // anything else
```

**The catalogue** (`Bar.qml`) maps a gadget's id to its chip, and says when it has something to show
(`relevant`) and something to say (`alert`: 1 or 2, for the "…" it may be behind):

```
launcher desktops scratchpads storage media camera screen clipboard cpu ram sensors network audio wifi
bluetooth health containers updates printers keyboard weather brightness battery clock tray power
```

**The layout** is `BarConfig`'s, in `~/.config/yk-qshell/bar.json`: each gadget's zone, order and mode —
`auto` (shown while relevant), `always` (dimmed when not), `menu` (only behind "…"), `off`. Names, glyphs,
default zones and priorities are in `BarConfig.gadgets`. Where a monitor leaves a zone too little room,
the lowest priorities give way to a "…" chip (`BarOverflow`); the launcher, the clock and the power button
never do. The settings (`modules/barconfig`) are opened by a right click on the bar, the "…" bubble,
the launcher's `>` actions or `qs ipc call bar settings`.

## 9. The modules

Each module is one subject. Its usual parts, by name:

| Part | Name | What |
| --- | --- | --- |
| gadget | `<Subject>Gadget` | its chip in the bar |
| compact view | `<Subject>Widget`, `…Indicator` | what the gadget draws |
| page | `<Subject>Panel`, `<Subject>Page` | a page of the side panel or of the centre carousel |
| manager | `<Subject>Menu` + `<Subject>Panel` | a `CenterMenu` singleton and its view |
| bubble | `<Subject>Bubble` | a `BubbleMenu` singleton |
| pop-ups | `…Popups`, `Toasts` | a stack, put in a `PopupStack` |
| screen view | `view` on a singleton | for `EveryScreen` / `ScreenOverlay` |
| IPC | `<Subject>Ipc` | an `IpcHandler`, one line in `shell.qml` |

| Module | Services | Gadget | Page | Manager / bubble | Other | IPC |
| --- | --- | --- | --- | --- | --- | --- |
| `audio` | `AudioService` | `AudioGadget` | `AudioPanel` (`audio`) | `Mixer` → `MixerPanel` | items, `VolumeSlider`, `MuteButton`, `LevelMeter`, `AudioGlyphs` | `mixer` |
| `appearance` | `Appearance` | — | — | `AppearanceMenu` → `AppearancePanel` (a section of the settings) | | (in `settings`) |
| `barconfig` | `BarConfig` | — | — | `BarSettings` → `BarSettingsPanel` | | (in `bar`) |
| `bluetooth` | `BluetoothService` | `BluetoothGadget` | `BluetoothPanel` (`bluetooth`) | `BluetoothManager` → `ManagerPanel` | `TransferPopups`, cards, `SignalBars` | `bluetooth` |
| `camera` | `CameraService` | `CameraGadget` | — | `CameraMenu` → `CameraPanel`; `CameraBubble` | `CapturePage`, `ProfilesPage`, `ControlRow`, `RangeSlider` | `camera` |
| `clipboard` | `ClipboardService` | `ClipboardGadget` | — | `ClipboardMenu` → `ClipboardPanel` | | `clipboard` |
| `control` | `NetworkSettings`, `BluetoothService`, `Notifications`, `DisplayService`, `AudioService`, `Brightness`, `SessionService` | — (the bar's status group) | `ControlCentre` (`control`) | — | `ControlTile`, `ControlButton`, `ControlLabel` | — |
| `clock` | `DateTime`, `Calendar`, `Notifications` | `ClockGadget` | `ClockPage` (`clock`) | — | `MonthGrid`, `Agenda`, `CalCell` | — |
| `desktops` | `VirtualDesktops`, `DesktopWindows` | `DesktopsGadget`, `ScratchpadsGadget` | — | `DesktopOptions` (bubble) | `Overview` and `DesktopOverlay` (screen views), `Wallpapers`, `MonitorOptions` | `desktops` |
| `display` | `DisplayService`, `KeyboardService`, `Brightness`, `IdleService` | `BrightnessGadget`, `KeyboardGadget` | — | `DisplayMenu` → `DisplayPanel` | `MonitorCard` | `display`, `brightness`, `keyboard` |
| `files` | `Files` | — | — | — | `FilePicker` | — |
| `health` | `HealthService` | `HealthGadget` | — | `HealthMenu` → `HealthPanel` | rows | `health` |
| `launcher` | `AppLauncher`, `Files` | `LauncherGadget` | — | `Launcher` → `FavoritesPanel`, `AppLauncherPanel` | `LauncherTools` (`=` `:` `/` `>`), `AppMenu` | (in `launcher`) |
| `lock` | `LockService` | — | — | — | `LockView` (for `SessionLock`) | — |
| `media` | `MediaService` | `MediaGadget` | — | `MediaBubble` | | `media` |
| `network` | `Network`, `NetworkSettings`, `WiFiService` | `NetworkGadget`, `WifiGadget` | `WiFiPanel` (`wifi`), `NetworkPage` (`network`) | `NetworkMenu` → `NetworkPanel` | views, `Glyphs` | `network` |
| `notifications` | `Notifications` | — | — | — | `NotificationPopups`, `NotificationList`, `NotificationCard`, `NotificationView` | — |
| `oci` | `ContainersService` | `ContainersGadget` | — | `ContainersMenu` → `ContainersPanel` | rows | `containers` |
| `power` | `Battery`, `Brightness`, `SessionService`, `IdleService` | `BatteryGadget` | `PowerPanel` (`power`) | `PowerMenu` → `PowerSettingsPanel` (a section of the settings: idleness, keep awake, the battery's profile and limit) | `BatteryIndicator`, `HistoryChart`, `PowerCard`, `PowerRow`, `PowerNote` | `power` |
| `printers` | `PrintersService` | `PrintersGadget` | — | `PrintersMenu` → `PrintersPanel` | | `printers` |
| `processes` | `ProcessesService`, `SystemStats` | — | — | `ProcessesMenu` → `ProcessesPanel` | `HostGlance`, `ProcessRow`, `TrendBox` | `processes` |
| `screen` | `ScreenService` | `ScreenGadget` | — | `ScreenBubble` | `ScreenEditor` (screen view) | `screen` |
| `sensors` | `Sensors` | `SensorsGadget` | `SensorsPage` (`sensors`) | — | `SensorsWidget` | — |
| `session` | `SessionService`, `LockService` | `PowerGadget` | — | `SessionMenu` → `SessionPanel` | | `session` |
| `storage` | `StorageService` | `StorageGadget` | — | `StorageMenu` → `StoragePanel`; `StorageBubble` | cards, `VolumeRow` | `storage` |
| `system` | `SystemStats`, `SystemInfo` | `CpuGadget`, `RamGadget` | `SystemPage` (`system`) | — | `CpuWidget`, `RamWidget` | — |
| `toasts` | many | — | — | — | `Toasts` (for a `PopupStack`) | — |
| `tray` | `TrayService` | `TrayGadget` | — | — | `TrayBar`, `TrayIcon` | — |
| `updates` | `UpdatesService` | `UpdatesGadget` | — | `UpdatesMenu` → `UpdatesPanel` | | `updates` |
| `weather` | `WeatherService` | `WeatherGadget` | — | `WeatherMenu` → `WeatherPanel` | `WeatherStrip` (on the clock page) | `weather` |

A module may use another module: the clock page shows `WeatherStrip` and `NotificationList`, the launcher's
`>` actions open the managers. A module never imports one that imports it back.

## 10. Containers and widgets

**Containers** (`containers/`):

| File | What |
| --- | --- |
| `BarTab` | The shape a pill sits in; never changes |
| `BarPill` | A zone's frame |
| `BarChip` | A gadget's chip: `page` / `menu` / `takesClick` / `takesRightClick`, highlight while shown |
| `PageStack` | A panel's pages, one at a time, all kept; `shown`, `done()`, `preferredHeight`; a page's `opened(page)` with a way back, `settingsAsked()` |
| `SettingsPanel` | The settings: the host and whether it is reached (`host`, `live`, told by `Settings`), the sections by group in a column (Ctrl+Tab, Ctrl+PgDown/PgUp step), the one shown beside under its title and `sectionAbout` |
| `Carousel` | A panel's pages side by side, swiped; `done()` |
| `CenterMenu` | The base of a manager in the middle of the screen |
| `BubbleMenu` | The base of a bubble |

**Widgets** (`widgets/`), all given their values:

| File | What |
| --- | --- |
| `PillButton` | A small button: glyph, word or both; `on`, `danger` |
| `FlatButton` | A flat round text button (a header's title, Today, an arrow) |
| `IconButton` | A square button with an image |
| `Field` | A labelled line of text; `secret`, `hint` |
| `SearchBox` | A list's search line; Esc empties it first |
| `ChoiceList` | One choice among a few, opened in place |
| `Segments` | A choice among a few, side by side |
| `ViewTabs` | A manager's views, as pills |
| `Meter` | A share as a thin bar, coloured past `warn` / `critical` |
| `CircularGauge` | A ring that fills |
| `GlowBar`, `GlowArc` | As glass has it: a bar (across or upright) and an arc, their fill a gradient along the whole track (`meterFrom` → `meterTo`, → `meterHot` for a temperature) with a glow; drawn by `Meter`, `Ring`, `CircularGauge`, `VolumeSlider`, the temperature in the bar and the cores |
| `HistoryGraph` | A figure over time, as btop draws it |
| `GlyphLabel` | A glyph and, smaller, a figure or a word (most gadgets) |
| `Banner` | One line across a manager: what failed, what to heed |
| `Caption`, `DimText` | A group's heading; a dim line beside a figure |
| `Format` | How sizes, shares, spans and moments are written (singleton) |

## 11. IPC

`qs ipc call <target> <function> [args]`. Each target is its module's `<Subject>Ipc`, except the bar's
three and the theme's.

| Target | Functions | Where |
| --- | --- | --- |
| `bar` | `toggle` `open` `close` `settings` `more <zone>` `mode <id> <mode>` `layout` `scale <monitor> <by>` | `Bar.qml` |
| `launcher` | `toggle` `open` `all` `query <text>` `close` | `Bar.qml` |
| `panels` | `toggle <page>` `close` | `Bar.qml` |
| `settings` | `open <section>` (`""` the last shown; again, it closes) `sections` | `Settings.qml` |
| `theme` | `set <name>` `list` | `themes/ThemeIpc` |
| `desktops` | `identify` `overview` | `desktops` |
| `mixer` | `toggle` `open <view>` `close` | `audio` |
| `bluetooth` | `toggle` `open <view>` `close` `send <address>` | `bluetooth` |
| `power` | `profile <name>` `cycle` `get` | `power` |
| `brightness` | `up` `down` `set <0-100>` `get` `keyboardUp` `keyboardDown` | `display` |
| `display` | `open [view]` (`idle`: the power's settings) `night` `sleep` `wake` `idle` | `display` |
| `keyboard` | `next` `previous` | `display` |
| `network` | `manager` `wifi` `vpn [name]` | `network` |
| `clipboard` | `menu` `pause` | `clipboard` |
| `storage` | `open` `drives` `space` `health` `bubble` | `storage` |
| `processes` | `open` `cpu` `memory` | `processes` |
| `health` | `open` `services` `logs` | `health` |
| `containers` | `open` `images` | `oci` |
| `screen` | `shot <target>` `record <target>` `stop` `bubble` | `screen` |
| `media` | `playPause` `next` `previous` `stop` `bubble` `status` | `media` |
| `camera` | `open` `view <name>` `apply <profile>` `save <name>` `profiles` `bubble` `photo` `record` | `camera` |
| `session` | `menu` `lock` `suspend` `keepAwake` | `session` |
| `updates` | `open [view]` `check` `upgrade` | `updates` |
| `weather` | `open [view]` | `weather` |
| `printers` | `open [view]` | `printers` |
| `superDown` | `press` `release` | `shell.qml` |

What a key opens appears on the monitor Hyprland has focused (`Screens.focused()`).

## 12. Themes

`themes/Theme.qml` is the one source of visual values, read by group: `Theme.colors.primary`,
`Theme.bar.chip.radius`, `Theme.sidePanel.width`, `Theme.animation.duration`, … Each group is a file
(`ThemeBar`, `ThemeSidePanel`, `ThemeWidget`, `ThemeColors`, …).

A theme is a JSON file — `themes/<name>.json`, or `~/.config/yk-qshell/themes/<name>.json`, which takes
the place of one of the same name:

```json
{
  "name": "Base",
  "palette": { "base": "#000000", "surface": "#262626", "text": "#ffffff", "primary": "#ffb870", … },
  "opacity": { "bar": 0.72, "panel": 0.72 },
  "set": { "surface.sheen": 0.10, "bar.chip.filled": true }
}
```

Every colour of every group derives from the palette's roles (`ThemeBase`, `ThemePalette`); `set`
overrides any value by its path. What a theme leaves out is the base theme's; a wrong name, role or path
is told in the log and left out. The file is watched and applied when saved. The choice is kept in
`~/.config/yk-qshell/theme.json`. Shipped: `base`, `catppuccin-latte`, `glass`.

**Glass.** The group `Theme.glass` (`ThemeGlass`) holds what a surface of glass is drawn with: its fill,
rim and relief (it casts no shadow and has no glow below), its own text and accent colours, a chip's
fill and border and what is chosen (`chipFill`, `chipBorder`, `chipDash`, `selectFill`, `selectBorder`,
`selectText`: the workspace in focus, a gadget whose panel is open, an open group), its radii. The theme
`glass` gives them the look of a console: graphite, a fine light edge, what is chosen in orange. It is off unless a theme sets
`glass.enabled`, as `glass` does; then the shared surfaces draw themselves as glass, and nothing else
changes:

| Where | What |
| --- | --- |
| `BarContainer` | three islands (`GlassPanel`) in place of the tabs; the reserved space ends as far below the islands as it starts above them |
| `BarZone` | the gadgets of one group (BarConfig's `group`: `status`, the volume, the radios, the warnings, the brightness, the battery) next to one another in one container, each opening its own |
| `ClockGadget`, `PowerGadget`, `BatteryIndicator` | the bell in a square, unseen notifications a count on its corner; the power button a square tinted with the critical colour; the battery's state below its share, in the OK colour while plugged in |
| `OverlayPanel` | the panel is a `GlassPanel` in place of its colour, relief and shadow: the centre dropdown, the side panel, the centre overlay (the launcher, every manager, the session menu) |
| `BubblePanel` | the body is a `GlassPanel`, with no tip |
| toasts, notification popups, Bluetooth transfers | their card is a `GlassPanel`, a level's border over it |
| `DesktopIndicator`, `ScratchpadIndicator` | each desktop and scratchpad a `Chip` |
| `SessionPanel` | the tiles as the design's power menu |
| `SystemGadget`, `SensorsGadget`, `NetworkGadget` | each on one line, as the design's centre island: `CpuSparkline` with `RamRing` (one chip), `TempMeter`, `NetworkLine` (the link's glyph and the rates, no name) in place of the two-line widgets |
| `SystemPage` | the readings as cards (`SystemWells`: each core's load, the memory and the swap with their last minute) in place of the bars |
| `SensorsPage` | the gauges as cards, their ring 270°; the history, the readings and the events each a `Card`; headings in capitals |
| `NetworkPage` | the connection, what comes and what goes as cards (`NetworkWells`), each way with its last minute |
| `AudioPanel` | the outputs, inputs and applications as `ViewTabs`; each device and stream a card, the default one tinted |
| `WiFiPanel` | the devices and the VPNs each a `Card`, their states as pills; each network a card (`NetworkListItem`), the one in use tinted cyan, Connect lit |
| `BluetoothPanel` | each device a card (`BluetoothListItem`), the connected one tinted; those in range under a heading |
| `ClockPage` | the time larger; the weather (`WeatherStrip`: the next days as tiles) and the calendar each a `Card`; the days as rounded squares (`CalCell`), today filled |
| `PowerPanel` | the battery, its chart and the lights each a `Card`; headings in capitals |
| network manager | its views as `ViewTabs`; the devices in a card, each state a pill (`DevicesView`) |

The widgets: `GlassPanel` (the surface), `Well` (a card sunk into it), `Card` (a section of a page: a
`Well` with its padding as glass has it, nothing of its own otherwise), `Chip` (a small button: active,
occupied, empty), `Ring` (a share as an arc). The shared controls draw themselves as glass too:
`ViewTabs` in a sunken tray, the view shown filled with the accent; `PillButton` sunk, lit ones tinted;
`Segments` the chosen one filled; `CircularGauge` a card with a `GlowArc` (`hot` for a temperature); `Meter`, `Ring`, `VolumeSlider` their glow; `HistoryGraph` takes a fill and a line width, and with `meter` the meter's gradient and glow (the memory, the swap, the CPU in the bar). A temperature's colour is `Theme.glass.heat()`: cyan below
`heatWarm` (50 °C), the accent below `heatHot` (65 °C), `hot` from there. The rest of the shell follows the palette and the values `glass.json`
sets. The blur behind is Hyprland's; `glass` wants a lower `ignore_alpha` and a stronger blur (README,
Blur).

## 13. Translations

Texts go through `Translation.tr("English text")`. The key is the English text; a missing key shows the
key. `translations/<locale>.json` holds each language (`it_IT.json`); `languageCode` is a locale or
`"auto"`. `scripts/i18n.py` lists texts a dictionary misses and keys no QML holds (`--prune` drops them);
`translations/external.txt` lists texts that come from elsewhere (the Plugins) and must stay.

## 14. What the shell keeps on disk

| File | Kept by | What |
| --- | --- | --- |
| `~/.config/yk-qshell/bar.json` | `BarConfig` | The bar's layout |
| `~/.config/yk-qshell/appearance.json` | `Appearance` | The choices of the section Appearance: `desktopsPerRow`, `scale` (by monitor, as Hyprland describes it: maker, model, serial number) |
| `~/.config/yk-qshell/theme.json` | `Theme` | The theme chosen |
| `~/.config/yk-qshell/themes/*.json` | the person | Their themes |
| `~/.config/yk-qshell/calendars`, `credentials.json`, `clients.json` | the person, read by `run.sh` | Calendar sources and accounts |
| `~/.local/state/yk-qshell/launcher.json` | `AppLauncher` | Pins and use |
| `~/.local/state/yk-qshell/camera.json` | `CameraService` | Camera chosen, profiles, capture options |
| `~/.local/state/yk-qshell/screen.json` | `ScreenService` | Capture options |
| `~/.local/state/yk-qshell/idle.json` | `IdleService` | Idle steps |
| `~/.local/state/yk-qshell/power.json` | `Battery` | Power saver on battery, and the profile to go back to |

What a Plugin keeps (the weather's place, the notifications) is the Plugin's, in the instance.

## 15. Tooling

- **`scripts/lint.sh [file…]`** — links `shell/` as the module `qs` in a temporary directory and runs
  qmllint as Quickshell loads it, with the import path that holds `Yoke/Interface` (`QML_IMPORT_PATH`, else
  `~/.local/lib/qt6/qml`). What qmllint cannot know of Quickshell's types is left out of the report;
  everything else fails. Run on the whole shell, it runs `layers.py` after.
- **`scripts/layers.py [--summary]`** — the rules of §3: imports by layer, services by layer, windows
  outside the main containers, modules named after a place, widgets named after a subject. Exit 1 on any.
- **`scripts/i18n.py [--prune]`** — the dictionaries against the QML.
- **`scripts/run.sh <QML import path>`** — builds what `app/plugins.yaml` records, installs the instance
  `yk-qshell` with the person's calendars, grants each Plugin its Manifest, starts it and the shell.
  It sets `MALLOC_CONF` for the shell, where it is not set: four jemalloc arenas, not four a CPU, given
  back in the background. Without it the threads of the calls to the Core leave hundreds of MB held unused.

## 16. Recipes

**A new subject.** `shell/modules/<subject>/` with a `qmldir` (`module qs.modules.<subject>`). Its service,
if it reads the system, in `services/` (a unit added to `app/` first), initialised in `shell.qml`.

**A gadget.** `modules/<subject>/<Subject>Gadget.qml`, a `BarChip` with `page`, `menu` or `takesClick`,
and its compact view. Then in `main_containers/Bar.qml`: the import, a `property Component _<id>`, and an
entry in `catalog` (with `relevant` and `alert` where it has them); in `BarConfig.gadgets`: its name, glyph,
zone and priority.

**A page of the side panel or of the centre.** The view in its module, declaring `preferredHeight` and,
where it needs them, `shown` and `signal done()`. Then in `SidePanelRight` (or `CenterDropdown`): the
module's import, a `property Component`, and an entry in `pages`. The id must be new across panels; it
then opens with `page: "<id>"` and `qs ipc call panels toggle <id>`.

**A manager.** `<Subject>Menu.qml`, a `pragma Singleton` `CenterMenu` with `contentId` and `content`, listed
`singleton` in the module's `qmldir`; the view a `FocusScope` with `preferredWidth`, `preferredHeight`,
`signal done()`, and Esc → `done()`. A gadget opens it with `menu: <Subject>Menu`. One that sets things up
names its `section`, title, glyph and group, and is listed in `main_containers/Settings`.

**A bubble.** `<Subject>Bubble.qml`, a `pragma Singleton` `BubbleMenu`; `show(anchor)` from a gadget with
`takesClick`.

**IPC.** `modules/<subject>/<Subject>Ipc.qml`, an `IpcHandler` with its `target`, listed in the `qmldir`;
one line `<Subject>Ipc {}` in `shell.qml`.

**A service that must know a view is shown.** A plain `property bool …Shown: false` on the service; a
`Binding` in the view (§4.4). Never `PanelManager` from a service.

**Before committing.** `scripts/lint.sh` — clean, both qmllint and the layers; `scripts/i18n.py` for new
texts.

## 17. Open points

- **`modules/desktops/Overview.qml`** (≈670 lines) holds the desktops' cards, their drag and drop, the
  window menu and the search in one file; their state is shared, which is why it has not been split.
- **`services/CameraService.qml`** (≈650 lines) is one Plugin's whole API — status, controls, profiles,
  preview, stills and recordings — over one kept file and one status stream; cohesive, if long.
- **`GlobalStates`** still carries properties from before the layers: `osdVolumeOpen`,
  `osdBrightnessOpen` and `overviewOpen` are read by nothing; `screenLocked` is read by `BarContainer` but
  set by nothing (the lock is `LockService.locked`).
- **One panel at a time**: `PanelManager` has a single active panel; opening one closes the others,
  the bubble included.
- **Page ids are global**: `PanelManager.registerPages` maps each id to one panel; two panels holding the
  same id would take it from each other.
