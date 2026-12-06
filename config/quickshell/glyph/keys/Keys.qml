import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components

// keybind cheat sheet: Super+H. Curated, grouped list of the rice's binds (shell panels, apps,
// windows, workspaces, media/utilities). Static on purpose — readable at a glance, not a dump of
// every 1..9/mouse repeat from keybinds.lua.
PanelWindow {
    id: root

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    function open() { shown = true; }
    function close() { shown = false; }
    function toggle() { shown ? close() : open(); }
    onVisibleChanged: if (visible) panel.forceActiveFocus()

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "glyph-keys"

    // the screen behind the sheet goes dark
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.45 * root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Stage {
        id: stage

        Rectangle {
            id: panel
            x: (stage.width - width) / 2
            y: (stage.height - height) / 2 - 14 + 20 * (1 - root.t)
            width: 1180
            height: col.height + 56
            opacity: root.t
            radius: Theme.corner(36)
            color: Theme.s1
            border { width: 1; color: Theme.s2 }
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape || (e.key === Qt.Key_H && (e.modifiers & Qt.SuperModifier))) {
                    root.close();
                    e.accepted = true;
                }
            }
            MouseArea { anchors.fill: parent } // click on panel doesn't close

            Column {
                id: col
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 18

                Row {
                    width: parent.width
                    Item {
                        width: parent.width - hint.implicitWidth
                        height: Math.max(title.implicitHeight, sub.implicitHeight)
                        Column {
                            spacing: 4
                            Num { id: title; text: "KEYBINDS"; font.pixelSize: 52 }
                            Lb { id: sub; text: "super + h to toggle · esc to close" }
                        }
                    }
                    Lb { id: hint; anchors.verticalCenter: parent.verticalCenter; text: "curated · see keybinds.lua for the full list" }
                }

                Row {
                    width: parent.width
                    spacing: 18

                    Column {
                        width: (parent.width - 36) / 3
                        spacing: 18
                        Group {
                            title: "shell"
                            items: [
                                ["super (tap)", "launcher"],
                                ["super + space", "deck / dashboard"],
                                ["super + a", "quick settings"],
                                ["super + i", "settings"],
                                ["super + n", "notifications / ward"],
                                ["super + v", "clipboard"],
                                ["super + .", "charms (emoji, symbols)"],
                                ["super + shift + w", "wallpapers"],
                                ["super + p", "vpn (clash verge)"],
                                ["super + h", "this keybinds sheet"],
                                ["super + l", "lock screen"],
                                ["super + shift + l", "sleep"],
                                ["ctrl + alt + del", "power menu"]
                            ]
                        }
                        Group {
                            title: "apps"
                            items: [
                                ["super + return", "terminal"],
                                ["super + shift + return", "browser"],
                                ["super + shift + k", "editor"],
                                ["super + e", "files"],
                                ["super + shift + a", "opencode (in terminal)"],
                                ["ctrl + alt + v", "audio settings"]
                            ]
                        }
                    }

                    Column {
                        width: (parent.width - 36) / 3
                        spacing: 18
                        Group {
                            title: "windows"
                            items: [
                                ["super + w", "close window"],
                                ["super + alt + space", "toggle floating"],
                                ["super + f", "fullscreen"],
                                ["super + alt + f", "bordered fullscreen"],
                                ["super + arrows", "focus window"],
                                ["super + shift + arrows", "move window"],
                                ["super + alt + arrows", "resize window"],
                                ["super + ,", "toggle group"],
                                ["super + u", "ungroup window"],
                                ["ctrl + super + \\", "center window"],
                                ["super + alt + \\", "pin as pip"],
                                ["super + shift + u", "kill (picker)"]
                            ]
                        }
                        Group {
                            title: "workspaces"
                            items: [
                                ["super + 1..9, 0", "go to workspace"],
                                ["super + shift + 1..9, 0", "move window to workspace"],
                                ["super + pgup / pgdn", "prev / next workspace"],
                                ["super + s", "special workspace"],
                                ["super + m", "music workspace"],
                                ["super + d", "communication workspace"],
                                ["super + r", "todo workspace"],
                                ["ctrl + shift + esc", "system monitor workspace"]
                            ]
                        }
                    }

                    Column {
                        width: (parent.width - 36) / 3
                        spacing: 18
                        Group {
                            title: "media & brightness"
                            items: [
                                ["media keys", "play / pause / next / prev"],
                                ["ctrl + super + space", "play / pause"],
                                ["ctrl + super + = / -", "next / previous track"],
                                ["xf86 audio raise/lower", "volume up / down"],
                                ["xf86 audio mute", "mute output"],
                                ["super + shift + m", "mute output"],
                                ["xf86 mic mute", "mute mic"],
                                ["brightness keys", "brightness up / down"]
                            ]
                        }
                        Group {
                            title: "utilities"
                            items: [
                                ["print / super + shift + s", "screenshot"],
                                ["super + alt + r", "record (region, audio)"],
                                ["ctrl + alt + r", "record (no audio)"],
                                ["super + shift + c", "color picker"],
                                ["ctrl + shift + alt + v", "type last clipboard entry"],
                                ["ctrl + super + alt + r", "restart rice"],
                                ["ctrl + super + shift + r", "kill rice"]
                            ]
                        }
                    }
                }
            }
        }
    }

    // one titled section of key → action rows
    component Group: Column {
        id: g
        property string title
        property var items: []
        width: parent.width
        spacing: 8

        Lb { text: g.title }
        Rectangle { width: parent.width; height: 1; color: Theme.s2 }
        Repeater {
            model: g.items
            Item {
                id: row
                required property var modelData
                width: g.width
                height: Math.max(k.implicitHeight, d.implicitHeight) + 4

                // key pill
                Rectangle {
                    id: pill
                    anchors.verticalCenter: parent.verticalCenter
                    width: k.implicitWidth + 18
                    height: k.implicitHeight + 10
                    radius: Theme.corner(10)
                    color: Theme.s2
                    Lb {
                        id: k
                        anchors.centerIn: parent
                        text: row.modelData[0]
                        color: Theme.fg
                        px: 10
                    }
                }
                Lb {
                    id: d
                    anchors { left: pill.right; leftMargin: 14; right: parent.right; verticalCenter: parent.verticalCenter }
                    text: row.modelData[1]
                    elide: Text.ElideRight
                }
            }
        }
    }
}
