import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Bar dropdown: slides/fades in under waybar; a click outside (HyprlandFocusGrab) dismisses it
PanelWindow {
    id: win
    property bool open: false
    property bool shown: false
    default property alias content: body.data
    signal dismissed

    visible: false
    color: "transparent"
    focusable: false
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-dropdown"
    margins.top: 6
    // float over windows: reserve no space, but stay below waybar's zone
    exclusiveZone: 0
    implicitWidth: body.childrenRect.width
    implicitHeight: body.childrenRect.height + 16

    onOpenChanged: {
        if (open) {
            visible = true;
            shown = true;
        } else {
            shown = false;
        }
    }

    Item {
        id: body
        width: childrenRect.width
        height: childrenRect.height
        opacity: win.shown ? 1 : 0
        transform: Translate {
            y: win.shown ? 0 : -14
            Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        onOpacityChanged: if (opacity === 0 && !win.shown) win.visible = false
    }

    HyprlandFocusGrab {
        windows: [win]
        active: win.open && win.visible
        onCleared: win.dismissed()
    }
}
