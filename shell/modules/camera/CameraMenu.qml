pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// CameraMenu — the cameras, in CenterOverlay ("center-overlay", contentId "camera"): the picture, which
// camera and how it captures, and its controls; from the bar's camera chip or `qs ipc call camera open`.
// The camera is on only while it is open.
CenterMenu {
    id: root

    contentId: "camera"
    content: Component { CameraPanel {} }

    // "camera" | "basic" | "exposure" | "color" | "advanced" | "profiles"
    view: "camera"
}
