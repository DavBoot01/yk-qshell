pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// PanelManager — central routing layer for overlay panels.
//
// Any source (widget click, keyboard shortcut, IPC) calls toggle/open/close
// to drive any panel window.  Panel containers react to activePanelId.
//
// ── Toggle semantics ──────────────────────────────────────────────────────────
//   same (panelId + contentId) → close
//   same panelId, different contentId → switch content (panel stays open)
//   different panelId → close current, open new
//
// Its callers are the main containers and the containers (BarChip, CenterMenu, BubbleMenu, PageStack,
// Carousel), never a module: a module's view that is done emits done(), and whoever shows it closes it; a
// page is told whether it is shown (`shown`).
//
// ── Usage from a bar chip ─────────────────────────────────────────────────────
//   BarChip { page: "audio" … }          a page, in whichever panel holds it (registerPages)
//   BarChip { menu: WeatherMenu … }      a manager in the middle of the screen (CenterMenu)
//
// ── Usage from a keyboard shortcut / IPC ─────────────────────────────────────
//   PanelManager.togglePage("audio", PanelManager.focusedScreen())
//
// ── Panel container side ──────────────────────────────────────────────────────
//   visible: PanelManager.activePanelId === "center-dropdown"
//   // Keep a local copy of activeContent (Binding { when: <this panel active> })
//   // so the content survives the close animation even if another panel opens.
//
// ── Panel ids ─────────────────────────────────────────────────────────────────
//   "center-dropdown", "side-right", "center-overlay", "bubble"
//   Only one panel is open at a time: opening one closes the others.
Singleton {
    id: root

    // Which panel window is currently open.  Empty string = all panels closed.
    property string    activePanelId:   ""

    // Identity key of the active content slot — used for toggle detection.
    property string    activeContentId: ""

    // The Component rendered inside the active panel.
    // Stays set after close() — panels keep their own copy for the close animation.
    property Component activeContent:   null

    // The ShellScreen on which the active panel should appear.
    // Initialized to the first available screen so PanelWindow always has a
    // valid binding; updated to the clicked screen on every open/toggle call.
    property var activeScreen: null

    Component.onCompleted: {
        // Populate with first screen so PanelWindow has a valid screen from startup.
        // Quickshell.screens is always populated by the time singletons initialize.
        if (activeScreen === null)
            activeScreen = Quickshell.screens[0] ?? null
    }

    // Every panel closed for a while, past the minute the services keep a panel's data: what it leaves is
    // collected now, rather than when the engine next fills its heap, which at rest takes hours.
    Timer {
        interval: 75000
        running: root.activePanelId === ""
        onTriggered: gc()
    }

    // The speech bubble's (BubblePanel, panel "bubble"): what it points at, and its body's width.
    property Item bubbleAnchor: null
    property real bubbleWidth:  280

    // ── Public API ────────────────────────────────────────────────────────────

    // Shows `content` in the speech bubble, pointing at `anchor`; the bubble finds its screen.
    function openBubble(contentId: string, content: Component, anchor: Item, width: real): void {
        root.bubbleAnchor = anchor
        root.bubbleWidth  = width
        root.open("bubble", contentId, content, null)
    }


    function open(panelId, contentId, content, screen) {
        root.backPage        = ""
        root.activeScreen    = screen ?? root.activeScreen
        root.activePanelId   = panelId
        root.activeContentId = contentId
        root.activeContent   = content
    }

    function close() {
        root.backPage        = ""
        root.activePanelId   = ""
        root.activeContentId = ""
        // activeScreen and activeContent kept alive during close animation
    }

    function toggle(panelId, contentId, content, screen) {
        if (root.isOpen(panelId, contentId))
            root.close()
        else
            root.open(panelId, contentId, content, screen)
    }

    // ── Pages ─────────────────────────────────────────────────────────────────
    // The pages the panels with pages of their own hold (SidePanelRight, CenterDropdown), page → panel, as
    // each registers them: whoever opens a page names it alone, and never the panel.
    property var pageOwners: ({})

    function registerPages(panelId: string, pages: var): void {
        const owners = Object.assign({}, root.pageOwners)
        for (const page of pages)
            owners[page] = panelId
        root.pageOwners = owners
    }

    // The panel holding `page`; "" for none.
    function panelOf(page: string): string {
        return root.pageOwners[page] ?? ""
    }

    // Opens `page` in its panel, or closes it where it is shown; false for a page no panel holds.
    function togglePage(page: string, screen: var): bool {
        const panel = root.panelOf(page)
        if (panel === "")
            return false
        root.toggle(panel, page, null, screen)
        return true
    }

    // ── The settings ──────────────────────────────────────────────────────────
    // One panel in the middle of the screen (contentId "settings") holds the managers that set things up:
    // a list of sections beside the one shown. A manager with a `section` (CenterMenu) is one of them,
    // and opening it shows the settings on its section; `sections` lists them in order, as the shell
    // registers them with the panel's content (main_containers/Settings).
    property var sections: []
    property Component settingsContent: null
    property string section: ""

    function registerSections(list: var, content: Component): void {
        root.sections = list
        root.settingsContent = content
        if (root.section === "" && list.length > 0)
            root.section = list[0].section
    }

    // The settings, on `section` (the last shown where "").
    function openSettings(section: string, screen): void {
        if (section !== "")
            root.section = section
        const menu = root.sections.find(m => m.section === root.section)
        if (menu)
            menu.open(screen)
    }

    // ── From one page to another ──────────────────────────────────────────────
    // A page may open another of its panel's (the control centre its Wi-Fi, its sound…: PageStack hears it
    // ask): the one it left is `backPage`, which back() returns to; "" where the page was opened by itself.
    property string backPage: ""

    function drill(page: string): void {
        const panel = root.panelOf(page)
        if (panel === "" || panel !== root.activePanelId) {
            root.togglePage(page, root.activeScreen)
            return
        }
        root.backPage = root.activeContentId
        root.activeContentId = page
    }

    function back(): void {
        if (root.backPage === "")
            return
        root.activeContentId = root.backPage
        root.backPage = ""
    }

    // Whether `page` is shown in its panel. Read in a binding, it follows.
    function isPageOpen(page: string): bool {
        const panel = root.panelOf(page)
        return panel !== "" && root.isOpen(panel, page)
    }

    // Whether `contentId` is shown in `panelId`.
    function isOpen(panelId: string, contentId: string): bool {
        return root.activePanelId === panelId && root.activeContentId === contentId
    }

    // The screen of the monitor Hyprland has focused (Screens.focused()), for the panels' callers.
    function focusedScreen(): var {
        return Screens.focused()
    }
}
