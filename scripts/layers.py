#!/usr/bin/env python3
"""Checks the shell's layers: what each may import.

The shell is built in layers, each using only those below it:

  main_containers  the windows: bars, side bars, floating and anchored panels, speech bubbles; where
                   they sit, their input and focus, how they open and close (shell/main_containers)
  modules          a subject's controls and views (audio, weather, desktops…), with its services; a
                   module does not know where it is shown (shell/modules/<subject>)
  containers       what holds widgets inside a main container: a pill, a chip, page tabs, a menu's
                   frame (shell/containers)
  widgets          basic, reusable, without context: a button, a field, a gauge (shell/widgets)

  services         the state and the actions, no drawing (shell/services)
  themes           the visual values (shell/themes)
  functions        pure helpers (shell/functions)

A window is a main container's: a file that creates one (PanelWindow, PopupWindow…), or is built on a
file that does, belongs in main_containers.

A layer imports its own and those it lists below. The services are a module's: a widget may use only
Translation (its texts), a container Translation and PanelManager (which panel is open). shell.qml, the
root, may import anything.

  scripts/layers.py            every file breaking a rule, and exit 1 if there is one
  scripts/layers.py --summary  only how many, by layer
"""

import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "shell"

BELOW = {
    "functions":       {"functions"},
    "themes":          {"themes", "functions"},
    "services":        {"services", "themes", "functions"},
    "widgets":         {"widgets", "services", "themes", "functions"},
    "containers":      {"containers", "widgets", "services", "themes", "functions"},
    "modules":         {"modules", "containers", "widgets", "services", "themes", "functions"},
    "main_containers": {"main_containers", "modules", "containers", "widgets", "services", "themes",
                        "functions"},
}
# The services a layer below the modules may use; None: all of them.
SERVICES = {
    "widgets":    {"Translation"},
    "containers": {"Translation", "PanelManager"},
}


def layer_of_path(rel: Path) -> str | None:
    """The layer a file is in, by its folder; None for the root (shell.qml)."""
    top = rel.parts[0]
    if len(rel.parts) == 1:
        return None
    return top if top in BELOW else "unknown"


def layer_of_import(module: str) -> str:
    """The layer of `import qs.<module>`."""
    top = module.split(".")[0]
    return top if top in BELOW else "unknown"


def service_names() -> set[str]:
    names = set()
    for line in (ROOT / "services" / "qmldir").read_text().splitlines():
        parts = line.split()
        if len(parts) >= 3 and not line.startswith("module"):
            names.add(parts[-3] if parts[0] == "singleton" else parts[0])
    return names


WINDOW = re.compile(r"\b(PanelWindow|PopupWindow|FloatingWindow|WlSessionLockSurface)\s*\{")


def windows(sources: dict[Path, str]) -> dict[Path, str]:
    """The files that are windows, each with why: the window it creates, or the window type it is built
    on (its root object's type, a file that is a window)."""
    found = {}
    for path, src in sources.items():
        m = WINDOW.search(strip_comments(src))
        if m:
            found[path] = m.group(1)
    names = {p.stem: p for p in found}
    grew = True
    while grew:
        grew = False
        for path, src in sources.items():
            if path in found:
                continue
            root = re.search(r"^([A-Z]\w*)\s*\{", strip_comments(src), re.M)
            if root and root.group(1) in names:
                found[path] = root.group(1)
                names[path.stem] = path
                grew = True
    return found


def strip_comments(src: str) -> str:
    src = re.sub(r"/\*.*?\*/", "", src, flags=re.S)
    return re.sub(r"//[^\n]*", "", src)


def check() -> list[tuple[str, str, str]]:
    services = service_names()
    found = []
    sources = {p: p.read_text() for p in sorted(ROOT.rglob("*.qml"))}
    windowed = windows(sources)
    for path, src in sources.items():
        rel = path.relative_to(ROOT)
        layer = layer_of_path(rel)
        if layer is None:
            continue
        if layer == "unknown":
            found.append((str(rel), layer, f"is in no layer ({rel.parts[0]}/)"))
            continue
        for m in re.finditer(r"^import qs\.([\w.]+)", src, re.M):
            target = layer_of_import(m.group(1))
            if target not in BELOW[layer]:
                found.append((str(rel), layer, f"imports qs.{m.group(1)} ({target})"))
        if path in windowed and layer != "main_containers":
            found.append((str(rel), layer, f"is a window ({windowed[path]}): a main container"))
        allowed = SERVICES.get(layer)
        if allowed is not None and re.search(r"^import qs\.services\b", src, re.M):
            used = set(re.findall(r"\b([A-Z]\w*)\.", strip_comments(src))) & services
            for name in sorted(used - allowed):
                found.append((str(rel), layer, f"uses the service {name}"))
    return found


def main() -> int:
    found = check()
    if "--summary" in sys.argv:
        for layer, n in sorted(Counter(layer for _, layer, _ in found).items()):
            print(f"{layer:16} {n}")
    else:
        for rel, layer, what in found:
            print(f"{rel}: {layer} {what}")
    print(f"layers.py: {len(found)} finding(s)" if found else "layers.py: clean")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
