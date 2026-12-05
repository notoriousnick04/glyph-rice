import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

// bottom-right Activate Linux watermark, for the meme. Per screen, Top layer over apps,
// no keyboard and click-through so it never eats input. Off by default (prefs → look).
PanelWindow {
    id: root

    anchors { right: true; bottom: true }
    implicitWidth: box.width + 36
    implicitHeight: box.height + 24
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "glyph-activate"

    Item {
        id: box
        anchors { right: parent.right; rightMargin: 18; bottom: parent.bottom; bottomMargin: 8 }
        width: col.width
        height: col.height

        Column {
            id: col
            spacing: 2
            Text {
                text: "Activate Linux"
                font { family: Theme.ui; pixelSize: 22; weight: Font.Light; letterSpacing: -0.5 }
                color: Theme.fg
                opacity: 0.22
            }
            Text {
                text: "Go to Settings to activate Linux."
                font { family: Theme.ui; pixelSize: 12; weight: Font.Light }
                color: Theme.fg
                opacity: 0.16
            }
        }
    }
}
