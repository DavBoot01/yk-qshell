# yk-qshell

A desktop shell for Wayland and Hyprland, written in QML with [Quickshell](https://quickshell.outfoxxed.me/), whose view of the system comes from a [Yoke](https://github.com/yoke-project) application: what the shell shows of the CPU, the memory, the temperatures, the network, the power, Bluetooth, the calendar and the virtual desktops is what the application's Plugins say, read through the interface contract with the QML binding of `yoke-sdk-cpp`. What belongs to the shell itself — the tray, the launcher — stays Quickshell's.

It is also a practical case for Yoke: where the shell needs something Yoke does not offer, the answer is
made in Yoke, not worked around here.

## Status

The shell is `my-qshell`'s: its bar, its centre pages, its side panels, its theme. Its services move onto
the application one at a time; until a service has, it reads the system as `my-qshell` did.

| Service | From |
| --- | --- |
| `SystemStats` — CPU, each core's usage and clock, memory, swap, the pressure on the CPU, the memory and the disks, and their last five minutes; the bar's CPU and RAM fade when no reading came for five seconds; a toast when the CPU is saturated or the memory low | `hw-monitor` 0.5.0 (streams `hw.cpu`, `hw.memory`, `hw.pressure`, question `hw.snapshot`, occurrences `hw.cpu.saturated`, `hw.memory.low`) |
| `Battery` — the battery, the power profile in the power page and as a glyph in the bar's battery chip where it is not the balanced one, `qs ipc call power profile <name>` and `cycle`; power-saver put on when the host goes on battery and the profile before put back after, where chosen (kept in `~/.local/state/yk-qshell/power.json`) | `power` 0.4.0 (stream and question `power.status`, question `power.profiles`, command `power.profile.set`) |
| `Network` | `network` 0.2.0 (streams and questions `network.status`, `network.link`); since when the link is up and its bytes since, `network` 0.7.0 |
| `WiFiService` | `network` 0.2.0 (stream `network.scan` while the Wi-Fi tab is open, question `network.access-points`, commands to scan, connect and disconnect) |
| `BluetoothService` — a bar chip and a Bluetooth tab in the right panel: the paired devices and those in range, each with what it is, its emblems and its signal; and the Bluetooth manager in the middle of the screen (`qs ipc call bluetooth toggle`, or the tab's button), as Blueman has it, in three views: the paired devices, each opened to its actions — connect, trust, block, rename, its audio profile in the mixer, remove —, the services it connects one by one and its details; the devices nearby, with those of no name on demand; and the adapter: its name, its power, its visibility, hidden, always or for a few minutes, and whether it may be paired with; a fourth view, Files, with the files sent and received; files sent to a device chosen in the shell's file picker (`qs ipc call bluetooth send <address>`); a file a device offers asked of the person over the screen, and one received told there with the way to open it; while files move, a bar under the chip's icon and the transfers in the tab | `bluetooth` 0.4.0, run with `--default-agent` (stream and question `bluetooth.status`, with a pairing waiting for the person; `bluetooth.devices` and `bluetooth.scan` while the tab or the manager is open; question `bluetooth.adapters`; commands to power, pair and cancel a pairing, connect and disconnect a device or one of its services, forget, answer a pairing, and set the adapter and a device: `bluetooth.adapter.set`, `bluetooth.device.set`; stream and question `bluetooth.transfers`, commands `bluetooth.send`, `bluetooth.transfer.cancel`, `bluetooth.transfer.answer`) |
| `Files` — the shell's file picker (`qs.modules.files.FilePicker`): the places, the files used lately, a folder's entries, a search by name, the hidden ones on demand, many chosen at once; a folder shown is listed again when it changes | `files` 0.1.0 (questions `files.places`, `files.list`, `files.recent`, `files.search`; stream `files.changes` while a picker is open) |
| `SystemInfo` — the operating system, its logo and addresses; the hostname and the kernel | `system-info` 0.2.0 (question `system.info`, its `os_release`); the desktop and the windowing system stay the session's, read from the environment |
| `Sensors` — new: a bar chip with the CPU's temperature and a dot for every other one, and a centre page with every sensor, one's history, and the occurrences | `sensors` 0.1.0 (stream `sensors.readings`, questions `sensors.snapshot` and `sensors.history`, its occurrences on the standing subscription; the level of each sensor is the Plugin's) |
| `Calendar` — new: the days with events marked on the clock page, and the selected day's agenda below it | `calendar` 0.2.0 (question `calendar.days` for the six weeks shown, asked again when the stream `calendar.upcoming` states a new revision), bound to `online-accounts` 0.2.0, which holds the accounts of a Microsoft or Google source |
| `AudioService` — the default output's volume and mute in the bar; the audio page as a quick mixer: every output and input with its volume and mute, the default chosen there, and every application playing or recording with its volume, its mute and the output or input it is moved to; and the mixer in the middle of the screen (`qs ipc call mixer toggle`, or the page's button), with the five views of a mixer: playback, recording, the output and input devices with their ports, and the cards with their profiles; a meter under every slider of the mixer; a thin meter under the volume in the bar while something plays, measured on the output alone, never on a microphone; the microphone red, with a dot, while an application records, and a toast that names it, a click on which opens the recording view | `audio` 0.3.0 (stream and question `audio.status`; `audio.streams` always, `audio.devices` while the page or the mixer is open; `audio.output.level` while an application plays; `audio.levels` while the mixer is; commands `audio.volume.set`, `audio.mute.set`, `audio.default.set`, `audio.stream.move`, `audio.profile.set` and `audio.port.set`) |
| `VirtualDesktops` — the bar's desktop indicator: the desktops of hyprland-vdm, which is active and which hold windows, adding and removing desktops, the monitor profile, the laptop's lid, arranging the monitors by hand and copying the profile for them, the slots for the cards that identify the monitors; a desktop's layout, the wallpaper each monitor shows, the scratchpads and the sticky windows | `desktops`, the Plugin [`io.github.davboot01.hyprland-vdm`](https://github.com/DavBoot01/yoke-plugin-hyprland-vdm) 0.9.0 (stream and question `desktops.status`, commands `desktops.switch`, `desktops.rename`, `desktops.window.move`, `desktops.profile.set`, `desktops.create`, `desktops.destroy`, `desktops.session`, `desktops.layout`, `desktops.properties.set`, `desktops.properties.reset`, `desktops.scratchpad`, `desktops.sticky` and `desktops.lid`, question `desktops.capture`); hyprland-vdm's notices reach the notification centre as desktop notifications |
| `DesktopWindows` — the overview: every desktop with its slots, where their monitors are, and the windows on them at their geometry, which are sticky, and the windows in its scratchpads; focusing a window, moving one to a desktop, a slot and a position; typing searches the windows by title and class, those that do not match fade, Tab goes through those that do and Enter focuses one | `desktops`, the same Plugin 0.8.0 (stream and question `desktops.windows`, which flows only while the overview is open; commands `desktops.window.focus` and `desktops.window.move`); the pictures of the windows are the shell's own, live captures of the toplevels matched by address |
| `StorageService` — new: the disks chip on the left of the bar, always there, with how many removable drives are plugged in; a right click on it shows the drives in a bubble, each unmounted with one click (`qs ipc call storage bubble`); and the disks manager in the middle of the screen (`qs ipc call storage open`, the system page's *Disks*, or a click on the chip), in three views: the drives — plugged in, this computer, other devices — each volume opened, mounted, unmounted, unlocked with its passphrase, locked, and a removable drive ejected, powered off and formatted after showing what will happen; the space of every filesystem; the drives' health. Toasts for a drive plugged in, one removed while mounted, little space left and a failing drive | `storage` 0.1.0 (streams and questions `storage.devices`, `storage.usage` while the Space view is open; questions `storage.health`, `storage.plan`; stream and question `storage.io`, always flowing, for the task manager's disks graph; commands `storage.mount`, `storage.unmount`, `storage.unlock`, `storage.lock`, `storage.eject`, `storage.power-off`, `storage.format`) |
| `ProcessesService` — new: the task manager in the middle of the screen (`qs ipc call processes open`, or the system page's *Processes*): above, as btop has them, the CPU over time — its usage, clock and temperature —, memory and swap over time, and each core's graph, usage and clock, over one, two or five minutes kept by `SystemStats` from the shell's start (from `hw-monitor` 0.5.0, which gives each core's clock); under them the pressure, the network's traffic and the disks' reads and writes over the same minutes; the processes searched and ordered, as a list or as a tree under their parents, every account's or one's, each opened to its command line and details, ended, killed (asked twice), paused, resumed, reniced and reloaded | `processes` 0.1.0, run with `--command-lines --top 30` (stream `processes.top` while open, questions `processes.list`, `processes.details`; commands `processes.signal`, `processes.renice`) |
| `HealthService` — new: the services and the journal in the middle of the screen (`qs ipc call health open`, the system page's *Services* and *Journal*, or the bar's warning while a unit has failed): the system's services and the account's own, the failed first, each opened to what systemd says of it and started, stopped, restarted, reloaded, enabled, disabled or its failure forgotten, polkit asking for the password; the journal newest first, by urgency, boot, unit and text, live, older a page at a time. Toasts for a failed unit and a critical message | `services` 0.3.0, run with `--interactive` (questions `services.list`, `services.failed`, `services.show`, `services.permissions`; stream `services.changes` while open; commands `services.<verb>` and `services.user.<verb>`); `logs` 0.1.0 (question `logs.entries`, stream `logs.follow` while the journal is open and live) |
| `ContainersService` — new: the containers in the middle of the screen (`qs ipc call containers open`, the system page's *Containers*, or the bar's chip while one runs): the containers, the running first, each opened to its output and record and started, stopped, restarted, paused, resumed, killed or removed; the images, the largest first, removed, and one pulled by its reference. Toasts for a container that stopped with an error, is unhealthy or ran out of memory | `containers` 0.1.0 (stream `containers.status`; `containers.list` and `containers.images` while open; questions `containers.logs`, `containers.inspect`; commands `containers.<verb>`, `containers.image.pull`, `containers.image.remove`) |
| `CameraService` — new: the cameras in the middle of the screen, as cameractrls has them (`qs ipc call camera open`, `qs ipc call camera view <camera\|basic\|exposure\|color\|advanced>`, or the camera chip on the left of the bar, lit while the camera is on): the picture, live, mirrored or as others see it; which camera, its format, its size and its rate, kept in `~/.local/state/yk-qshell/camera.json` and chosen again when the unit starts; the camera's own controls, grouped as Basic, Exposure, Color and Advanced — sliders, switches, choices —, each back to its default, or all at once; profiles — a camera's controls saved by name, applied with one click or `qs ipc call camera apply <profile>`, and one for each camera given at every start, since a camera loses its controls when unplugged or at a restart. A right click on the chip opens a bubble: which camera, a small picture, a still or a recording — each after its own delay, 0 to 10 s —, the encoder (auto, VAAPI, NVENC, x264, those that work here) and the sound recorded (none, the default microphone, or a source), all kept; files go to the XDG Pictures and Videos folders, under Camera, and a toast opens them. A recording goes on with the bubble shut, its time in the chip. The camera, and its light, is on only while the panel or the bubble is open, or a recording is made | `camera`, the Plugin `com.yoke.camera` 0.2.0 bound to `/dev/video0` (questions `camera.status`, `camera.devices`, `camera.controls`; commands `camera.select`, `camera.control.set`, `camera.controls.apply`, `camera.control.reset`, `camera.photo`, `camera.record.start`, `camera.record.stop`; question `camera.encoders`; stream `camera.preview`, a JPEG as a `data:` URL, at most 15 a second, while the panel is open) |
| `MediaService` — new: the player at hand in a bar chip — whether it plays, its title —, a middle click plays or pauses it; a click opens a bubble with its picture, its title, its artists and album, where it is in the track (a click or a drag goes elsewhere), previous, play or pause and next, the player's own volume, and the players, one pill each, to choose the one the rest acts on. A toast when a player begins a track, and after a media key (`qs ipc call media playPause \| next \| previous`) | `media`, the Plugin [`com.yoke.media`](https://github.com/yoke-project/yoke-plugin-media) 0.1.0 (stream and question `media.status`; commands `media.control`, `media.seek`, `media.volume.set`; occurrence `media.track.changed`) |
| `ScreenService` — new: a still or a recording of the screen, from a chip on the left of the bar: a click opens a bubble — this screen, an area drawn or every screen; a still or a recording, each after its own delay; the still put on the clipboard; the sound that plays recorded; drawn on before it is kept —, all kept in `~/.local/state/yk-qshell/screen.json`. Drawn on, a still opens over the screen with a bar of tools — pen, highlighter, arrow, rectangle, ellipse, text, pixelate —, six colours and three widths, undo and redo; Enter keeps it, written over the still and copied, Esc keeps it as taken; a right click takes a still of an area at once. Files go to the XDG Pictures and Videos folders, under Screenshots and Recordings, and a toast opens them. A recording goes on with the bubble shut, red in the chip with its time, and a click stops it. `qs ipc call screen shot <screen\|area\|all>`, `record`, `stop`, `bubble` | `screen`, the Plugin [`com.yoke.screen`](https://github.com/yoke-project/yoke-plugin-screen) 0.1.0 (stream and question `screen.status`; commands `screen.shot`, `screen.record.start`, `screen.record.stop`; occurrences `screen.shot.saved`, `screen.recording.saved`, `screen.recording.failed`); a recording needs wf-recorder |
| `LockService`, `IdleService` — new: the lock screen, drawn by the shell over every monitor (`WlSessionLock`): the blurred wallpaper, the time, the account, the password checked by PAM, the battery, the layout and the player; locked from the power page, the session panel, `qs ipc call session lock`, logind's Lock, and before the host sleeps; idleness in steps kept in `~/.local/state/yk-qshell/idle.json` — dim, lock, screens off, suspend (on battery, or on mains too) —, respecting inhibitors and the session's keep-awake, chosen in the display manager's Idle view | `session` 0.2.0, run with `--client-locker --lock-before-sleep` (command `session.locker.set`; the status's `lock_wanted`): logind's Lock and Unlock, and the sleep held until the shell has locked |
| `DisplayService`, `KeyboardService` — new: the display manager in the middle of the screen (`qs ipc call display open [monitors\|night\|idle\|keyboard]`, the power page's *Display…*, the system page's *Display*): each monitor's mode, scale, rotation, VRR, on and off, its power; the night light, its warmth and its schedule — by hand, between two times, from sunset to sunrise at the weather's place —, toggled from the power page or `qs ipc call display night`; the keyboard's layouts, added from XKB's list, and a bar chip with the layout in use where there are more than one (`qs ipc call keyboard next`) | `display`, the Plugin [`com.yoke.display`](https://github.com/yoke-project/yoke-plugin-display) 0.1.0 (stream and question `display.status`; commands `display.monitor.set`, `display.power.set`, `display.nightlight.set`; the night light through `wlr-gamma-control`); `keyboard`, the Plugin [`com.yoke.keyboard`](https://github.com/yoke-project/yoke-plugin-keyboard) 0.1.0 (stream and question `keyboard.status`, question `keyboard.layouts`, commands `keyboard.layout.switch`, `keyboard.layouts.set`) |
| `UpdatesService` — new: what waits to be installed, from pacman's repositories and the AUR, in the middle of the screen (`qs ipc call updates open`, the system page's *Updates*, or the bar's chip while something waits): the packages searched, looked for again, upgraded in a terminal; Arch's news; a reboot wanted after a new kernel. Toasts for each | `updates`, the Plugin [`com.yoke.updates.arch`](https://github.com/yoke-project/yoke-plugin-updates-arch) 0.1.0, run every 3 h (stream and question `updates.status`, command `updates.check`, occurrences `updates.available`, `updates.news`, `updates.reboot`); the repositories are synchronised into a copy, never the system's |
| `WeatherService` — new: the weather under the date on the clock page, in a bar chip, and in the middle of the screen (`qs ipc call weather open`): now, the next 24 hours and the next 7 days; the place looked for by its name, Celsius or Fahrenheit | `weather`, the Plugin [`com.yoke.weather`](https://github.com/yoke-project/yoke-plugin-weather) 0.1.0 (stream and question `weather.status`, question `weather.places`, commands `weather.settings.set`, `weather.refresh`), from Open-Meteo |
| `PrintersService` — new: the printers in the middle of the screen (`qs ipc call printers open`, the system page's *Printers*, or the bar's chip while a job waits or a printer needs a hand): each printer's state and troubles, made the default, a test page, stopped and started; the jobs, each cancelled. Toasts for a printer that needs a hand, toner or ink low, a job printed | `printers`, the Plugin [`com.yoke.printers`](https://github.com/yoke-project/yoke-plugin-printers) 0.1.0 (stream and question `printers.status`; commands `printers.job.cancel`, `printers.default.set`, `printers.enable.set`, `printers.test`; occurrences `printers.attention`, `printers.supply.low`, `printers.job.done`), from CUPS |
| `Notifications` — the notification centre on the clock page, by application: of one with more than one the newest, the rest behind a click, an application's cleared at once; actions, and a reply in text where the application asks for one (KDE's inline-reply), in the popups too; do-not-disturb for an hour, three, until tomorrow or until turned off, its end shown | `notifications` 0.2.0 (stream and question `notifications.list`; commands `notifications.dismiss`, `notifications.dismiss.all`, `notifications.invoke`, `notifications.reply`, `notifications.seen`, `notifications.dnd.set` with `minutes` or `until`) |
| `NetworkSettings` — VPN: the WireGuard and VPN profiles in the Wi-Fi page, each switched up and down, a glyph by the Wi-Fi chip while one is up, `qs ipc call network vpn [name]`; a WireGuard `.conf` or an OpenVPN `.ovpn` imported from the network manager's file picker | `network` 0.5.0 (question `network.profiles`, commands `network.profiles.activate`, `network.profiles.deactivate`, `network.vpn.import`) |
| `LauncherTools` — the launcher's field beside the applications: `=` or a sum typed as it is, the calculator, the result copied; `:` emoji by name, copied; `/` files under the home folder by name, opened; `>` the shell's actions — lock, suspend, restart, a still of an area, a recording, the night light, do not disturb, keep awake, a VPN, the next layout, the managers —; `qs ipc call launcher query <text>` | Quickshell, the emoji's names from Unicode (`assets/emoji/emoji.json`); files from `files` 0.1.0 (question `files.search`) |
| `BarConfig` — the bar arranged: every gadget in a zone (left, centre, right), in order, and in one of four ways — *auto* (shown while it has something to show, as before), *always* (shown anyway, dimmed while it has nothing), *menu* (only behind the zone's "…"), *off*. Kept in `~/.config/yk-qshell/bar.json`, one for every monitor; changed in the bar's settings — a right click on the bar where no chip is, "Arrange the bar" in the "…" bubble or among the launcher's actions, `qs ipc call bar settings` —, where each gadget is dragged to its place or moved with ← →, and followed at once. Where a monitor leaves a zone too little room, its gadgets of lowest priority give way to a "…" chip, which opens them in a bubble, each still working; the "…" carries a dot where one behind it has something to say. The launcher, the clock and the power button never give way. `qs ipc call bar layout`, `bar mode <id> <auto\|always\|menu\|off>`, `bar more <zone>` | Quickshell |
| `TrayService`, `AppLauncher` | Quickshell: the shell's own, and they stay so |

## Layout

| Path | What it is |
| --- | --- |
| `app/` | The Yoke application, made with `yoke-compose`: its Plugins (`plugins.yaml`, `manifests/`) and the channel `shell`, a local socket that no unit is launched for. It admits more than one client, since Quickshell reloading the shell attaches the new one before the old has let go |
| `shell/` | The Quickshell configuration. `services/Yoke.qml` holds the one attachment to the channel; `services/StreamJoin.qml` joins a Plugin's present to what its stream brings after, by the sequence the Plugin states, and the services are built on the two |
| `scripts/run.sh` | Installs the application as the instance `yk-qshell`, with the person's calendars, starts it, grants its Plugins what they declare, and starts the shell beside it |
| `scripts/lint.sh` | Lints the shell with `qmllint`, as Quickshell loads it (the module `qs`), leaving out what qmllint cannot know of Quickshell's types; run on the whole shell, it checks its layers too (`scripts/layers.py`) |
| `scripts/layers.py` | Checks the shell's layers (below): a file that imports a layer above its own, a widget, a container or a module using a service it may not, a window outside the main containers, a module named after a place, a widget named after a subject |
| `docs/architecture.md` | How the shell is built and what it holds, in detail |
| `scripts/i18n.py` | Checks `shell/translations/` against the QML: a text shown through `Translation.tr` that a dictionary misses, a key no QML holds any more (`--prune` drops those) |

### Layers

The shell is built in layers, each using only those below it:

| Layer | Folder | What it is |
| --- | --- | --- |
| main containers | `shell/main_containers/` | The windows: bars, side bars, floating panels, panels anchored to a screen's edge, speech bubbles. Where they sit, their input and focus, how they open and close. A bar never changes shape; a panel may grow and reshape, by itself, never by the bar |
| modules | `shell/modules/<subject>/` | A subject's controls and views — audio, weather, desktops… — with its services and its IPC (`<Subject>Ipc`). A module does not know where it is shown: it offers its views (a gadget for the bar, a page, a bubble, a manager), and a main container places them; a view that is done emits `done()`, a page is told whether it is `shown`, and no module uses `PanelManager`. Named after its subject, never after a place |
| containers | `shell/containers/` | What holds widgets inside a main container: a pill, a chip, a panel's pages (`PageStack`, `Carousel`), a manager's or a bubble's opening (`CenterMenu`, `BubbleMenu`) |
| widgets | `shell/widgets/` | Basic, reusable, without context: a button, a field, a gauge. Given their values, they read no service but `Translation`; none is named after a subject |

Below them, `shell/services/` (state and actions, nothing drawn), `shell/themes/` and `shell/functions/`.
`scripts/layers.py` checks the rules.

How the shell is built and what it holds — the services and their units, the windows, the panels and the
views they show, the bar, every module, the IPC, the files kept, and how to add a module, a gadget, a page
or a service — is told in [`docs/architecture.md`](docs/architecture.md).

## Running it

Yoke's programs, 0.17.0 or newer:

```sh
for p in yoke yoke-compose yoke-core yoke-guardian yoke-auth; do
  go install "github.com/yoke-project/yoke/cmd/$p@latest"
done
```

The QML binding, from `yoke-sdk-cpp`, installed where Quickshell can import it. On a distribution whose
protobuf is not the one the family's committed definitions were generated with, `just build-here` builds it
on definitions generated by the machine's own `protoc`:

```sh
git clone https://github.com/yoke-project/yoke-sdk-cpp && cd yoke-sdk-cpp
just build-here        # or `just build` where the committed definitions compile
cmake --install build-here --prefix ~/.local
```

Then, with the import path that holds `Yoke/Interface`:

```sh
scripts/run.sh ~/.local/lib/qt6/qml
```

The first run builds each Plugin from the tag `app/plugins.yaml` records.

Before a commit, `scripts/lint.sh` (with that import path in `QML_IMPORT_PATH`, where it is not the one above) and `scripts/i18n.py`
should both be clean. A text is written in English, as the key `Translation.tr` takes, and its Italian goes in
`shell/translations/it_IT.json`.

The application runs as an installed instance, `yk-qshell`, not as a run: `calendar` and `online-accounts`
need secrets, which a run's empty store cannot hold. The instance is kept between runs, with its accounts and
what `calendar` last read of each source; a change to `app/`, or to the sources, installs a version of its own
and moves the instance to it.

### Calendars

The sources are the person's and stay outside the repository, under `~/.config/yk-qshell`:

| File | What it holds |
| --- | --- |
| `calendars` | one source a line, as `calendar` takes it: `<id>=<kind>:<location>`, with `ics`, `caldav`, `dir`, `microsoft` or `google` |
| `credentials.json` | the sources' credentials, by source: a username and a password, or the private `url` of an `ics` source |
| `clients.json` | `online-accounts`' clients, by provider, for a Microsoft or Google source |

```text
team=caldav:https://dav.example.org/cal/team/
holidays=ics:https://example.org/it.ics
```

The directory `~/.local/share/yk-qshell/calendars` is always a source, `local`: any `.ics` file put there is
read. A Microsoft or Google account is signed in once, in `online-accounts`, asking for the calendar's scope.

### Virtual desktops

The desktops are hyprland-vdm's, through the unit `desktops`; without Hyprland or hyprland-vdm, `VirtualDesktops.available` is false and `reason` says why. For hyprland-vdm's notices to reach the unit, and from it the notification centre, hyprland-vdm sends them as events, in its configuration:

```lua
vdm.defaults{ notify_via = "events" }
```

The options bubble of a desktop adds a desktop at the end and removes the desktop it shows when the number of desktops can change, that is with `vdm.desktops{ min, max }` (hyprland-vdm 0.5.0 or newer). With `dynamic`, hyprland-vdm adds and removes the empty desktops itself, and the bubble only says so.

After a restart of Hyprland, hyprland-vdm 0.7 puts the applications that open again back where they were. Until each has opened, the options bubble says how many windows still wait for their place, and *Forget them* drops them, so that those applications open where Hyprland puts them.

To make a monitor profile without writing it, *Arrange monitors* in the options bubble stops hyprland-vdm's profiles (hyprland-vdm 0.8) and opens wdisplays. Once the monitors are where they should be, *Copy profile* puts the profile for them on the clipboard, under the name in the field (the profile applied, by default); pasted into `hyprland.lua` in place of the old one, it takes effect at the next reload, which also ends the arranging. *Cancel* puts the monitors back to the profile. Close wdisplays before cancelling: while it is open its arrangement stays.

To tell the monitors apart, a card in the middle of every monitor shows for a few seconds its slot, its declaration and connector, the desktop it shows and the monitor profile; a monitor hyprland-vdm does not manage says so. It comes from the options bubble (*Identify monitors*) or from a key binding:

```lua
hl.bind("SUPER + ALT + I", hl.dsp.exec_cmd("qs ipc -p /path/to/shell call desktops identify"))
```

When the desktop changes, a smaller card shows the new desktop's number and name on every monitor that shows it (`DesktopOverlay.osdEnabled`). The cards take no clicks; their layer namespace is `myshell:desktops`.

The overview shows the desktops as miniatures in a panel in the middle of the focused monitor: in each card the desktop's slots are where their monitors are, and the windows on them are live pictures, or their class where the window cannot be captured. A click on a desktop switches to it, a click on a window focuses it; dragging a window onto a slot of any desktop moves it there (a floating window lands where it is dropped, a tiled one where the layout puts it), and the panel stays open. A window that hyprland-vdm moved away from a monitor that went away carries a badge with that monitor's name (↩ home_2): it goes back there when the monitor returns (hyprland-vdm 0.6). Esc or a click outside closes it. It opens from the options bubble (*Overview*) or from a key binding:

```lua
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("qs ipc -p /path/to/shell call desktops overview"))
```

Each desktop can have its own layout (hyprland-vdm 0.9): the options bubble shows it and picks another until the next reload of the configuration (`dwindle`, `master`, `scrolling`, `monocle`); *As configured* puts back what `hyprland.lua` says.

The shell draws the wallpaper of the desktop each monitor shows, declared with `vdm.desktop(n, { wallpaper = "~/Pictures/…" })` or for every desktop with `vdm.desktops{ wallpaper = … }` (hyprland-vdm 0.9); a change of desktop fades from one to the next. A monitor whose desktop has no wallpaper gets nothing from the shell, so a program such as hyprpaper still draws there; where every desktop has one, that program is not needed. The layer namespace is `myshell:wallpaper`; `Wallpapers.enabled` turns it off.

The scratchpads declared with `vdm.scratchpad` (hyprland-vdm 0.10) are pills in the bar, next to the desktops, for the desktop shown: filled while the scratchpad shows on a monitor, outlined while it holds windows, dim while it is empty. A click summons it on the focused monitor, or dismisses it; a right click puts the focused window into it, or takes it out when it is in it. In the overview, under each desktop, its scratchpads that hold windows show them; the desktop shown has every scratchpad, empty ones too. Dragging a window onto one of those puts it into the scratchpad, dragging a scratchpad's window onto a slot takes it out there, and a click on a scratchpad of the desktop shown summons or dismisses it.

A sticky window (hyprland-vdm 0.11), on every desktop of its monitor, carries a pin in the overview. A right click on a window in the overview opens a menu: *On every desktop* or *Only on its desktop*, and *Into the scratchpad …* of the desktop shown.

### The launcher

The logo at the left of the bar opens the launcher in the middle of the screen, and a click again closes
it. It opens on the favourites: the applications pinned, in the order they were pinned, then the most used,
up to two rows. Typing goes on in every application, with what was typed, as do Tab and *All applications*;
there typing filters them, and Backspace in the empty field goes back to the favourites. The arrows move
through them, Enter or a click starts one, Esc closes the launcher. The applications are the desktop entries
Quickshell reads, not a Plugin's.

A right click on an application, in either face, pins it or unpins it; a pin marks it. What is pinned and
how often each application was started stay in `$XDG_STATE_HOME/yk-qshell/launcher.json`.

Bound to a key in Hyprland, `qs ipc call launcher toggle` opens it on the focused monitor, and
`qs ipc call launcher all` opens every application at once. On the Super key alone, released with no other
key pressed meanwhile, so every `SUPER + <key>` stays free:

```lua
hl.bind("SUPER + SUPER_L",
    hl.dsp.exec_cmd("qs ipc -p /path/to/yk-qshell/shell call launcher toggle"),
    { release = true })
```

### Themes

A theme is a JSON file: those that come with the shell are in `shell/themes/` (`base`, `catppuccin-latte`), a
user's own in `~/.config/yk-qshell/themes/`, where one of the same name takes the shell's place. It gives a
palette of roles — `base` (the surfaces), `surface`, `text`, `textDim`, `primary`, `outline`, `shade`, `ok`,
`warn`, `critical`, `selection` — and the opacity of the bar and of the panels; every colour of the shell
follows from them. Anything else, by its path in `Theme`, goes in `set`:

```json
{
    "name": "My theme",
    "palette": { "base": "#1e1e2e", "text": "#cdd6f4", "primary": "#cba6f7" },
    "opacity": { "bar": 0.85, "panel": 0.95 },
    "set":     { "bar.chip.filled": true, "rounding.card": 10 }
}
```

What it leaves out is the base theme's; a role or a path it gets wrong is told in the log. A theme is
applied as soon as its file is saved. `qs ipc call theme set <name>` chooses one, kept in
`~/.config/yk-qshell/theme.json`; `qs ipc call theme list` lists them. The full contract is
`shell/themes/Theme.qml` and the groups beside it.

### Blur

The bar and the panels are translucent black; the blur behind them is Hyprland's, asked for by a layer rule
on the shell's namespaces (`myshell:bar`, `myshell:side-right`, `myshell:center-dropdown`, …). In
`hyprland.lua` (Hyprland 0.55 or newer):

```lua
hl.layer_rule({
    name         = "yk-qshell-blur",
    match        = { namespace = "^myshell:.*$" },
    blur         = true,
    ignore_alpha = 0.45, -- the panels (0.72) are blurred, the side panel's dim (0.40) and the gaps are not
})
```

`hyprctl eval '<the same call>'` applies it to the running compositor without a reload.

The theme `glass` (`qs ipc call theme set glass`) is graphite with an orange accent: its surfaces are
barely translucent (0.92 at the top), and its dims 0.25. Give it an `ignore_alpha` of 0.3, and a stronger blur, as its design has:

```lua
hl.layer_rule({
    name         = "yk-qshell-blur",
    match        = { namespace = "^myshell:.*$" },
    blur         = true,
    ignore_alpha = 0.3,
})
hl.config({ decoration = { blur = { size = 10, passes = 3, vibrancy = 0.17 } } })
```

## Licence

Licensed under the Apache License 2.0, as Yoke is. Quickshell, which runs the shell, is licensed under the
LGPL 3.0; the shell is a configuration it loads, and the two licences go together.
