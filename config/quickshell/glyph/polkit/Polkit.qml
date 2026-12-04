import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs
import qs.components

// polkit agent: replaces polkit-gnome. Glyph-native auth modal — same overlay language as
// launcher/power, but quieter than power: red lock dot, Doto heading, launcher-style input pill,
// keyboard hints instead of generic buttons. The shell owns the session agent.
PanelWindow {
    id: root

    readonly property var flow: agent.flow
    readonly property bool active: agent.isActive && !!flow
    property bool fail: false

    function reset() {
        fail = false;
        field.text = "";
        field.forceActiveFocus();
    }

    Connections {
        target: root.flow
        function onIsResponseRequiredChanged() { if (root.flow?.isResponseRequired) root.reset(); }
        function onSupplementaryMessageChanged() { if (root.flow?.supplementaryIsError) root.fail = true; }
        function onAuthenticationFailed() {
            root.fail = true;
            field.text = "";
            field.forceActiveFocus();
        }
        function onAuthenticationSucceeded() { root.fail = false; }
    }
    onActiveChanged: {
        if (active) reset();
        else { fail = false; field.text = ""; }
    }

    function submit() {
        if (!flow?.isResponseRequired) return;
        flow.submit(field.text);
        field.text = "";
    }
    function cancel() { flow?.cancelAuthenticationRequest(); }

    visible: active
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "glyph-polkit"

    PolkitAgent {
        id: agent
        path: "/org/quickshell/PolkitAgent"
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.fade(Theme.bg, 0.72)
        opacity: root.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        MouseArea { anchors.fill: parent; onClicked: root.cancel() }
    }

    Stage {
        id: stage
        focus: true

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: 640
            height: col.implicitHeight + 72
            radius: Theme.corner(44)
            color: Theme.s1
            border { width: 1; color: Theme.s2 }
            opacity: root.active ? 1 : 0
            scale: root.active ? 1 : 0.97
            y: root.active ? 0 : 16
            Behavior on opacity { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
            Behavior on scale { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
            Behavior on y { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
            MouseArea { anchors.fill: parent }

            Column {
                id: col
                x: 36; y: 36
                width: parent.width - 72
                spacing: 0

                Row {
                    spacing: 12
                    Rectangle {
                        width: 10; height: 10; radius: 5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.accent
                    }
                    Lb { text: "system  ·  authentication"; color: Theme.grey }
                }

                Num {
                    topPadding: lead + 18
                    bottomPadding: lead + 8
                    text: "UNLOCK"
                    font.pixelSize: 96
                    color: Theme.fg
                }

                Text {
                    width: parent.width
                    text: root.flow?.message ?? "An application is requesting authentication."
                    wrapMode: Text.Wrap
                    font { family: Theme.ui; pixelSize: 20; weight: Font.Medium }
                    color: Theme.fg
                }

                Text {
                    visible: !!text
                    topPadding: 8
                    width: parent.width
                    text: root.flow?.actionId ?? ""
                    wrapMode: Text.WrapAnywhere
                    font { family: Theme.mono; pixelSize: 12; letterSpacing: 0.4 }
                    color: Theme.mute
                }

                Text {
                    visible: !!text
                    topPadding: visible ? 14 : 0
                    width: parent.width
                    text: {
                        const id = root.flow?.selectedIdentity;
                        if (!id) return "";
                        try { return id.toString ? id.toString() : String(id); } catch (e) { return ""; }
                    }
                    font { family: Theme.ui; pixelSize: 14 }
                    color: Theme.grey
                }

                Item { width: 1; height: 26 }

                Rectangle {
                    id: inputBox
                    width: parent.width
                    height: 66
                    radius: Theme.corner(33)
                    color: Theme.s2
                    border { width: 1; color: root.fail ? Theme.accent : (field.activeFocus ? Theme.s3 : "transparent") }
                    Behavior on border.color { ColorAnimation { duration: Theme.t / 2 } }

                    Icon {
                        id: keyIcon
                        x: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u{F033E}"
                        color: root.fail ? Theme.accent : Theme.grey
                        font.pixelSize: 22
                    }

                    TextInput {
                        id: field
                        anchors { left: keyIcon.right; leftMargin: 16; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                        font { family: Theme.ui; pixelSize: 22 }
                        color: Theme.fg
                        echoMode: (root.flow?.responseVisible ?? false) ? TextInput.Normal : TextInput.Password
                        selectionColor: Theme.s3
                        clip: true
                        focus: true
                        cursorDelegate: Rectangle {
                            width: 2
                            color: Theme.accent
                            Timer { running: field.activeFocus; interval: 500; repeat: true; onTriggered: parent.opacity = 1 - parent.opacity }
                        }
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_Escape) { root.cancel(); e.accepted = true; }
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.submit(); e.accepted = true; }
                        }
                        Text {
                            visible: !field.text
                            x: 2
                            text: root.flow?.inputPrompt ?? "Password"
                            font: field.font
                            color: Theme.mute
                        }
                    }
                }

                Text {
                    visible: !!text
                    topPadding: 14
                    width: parent.width
                    text: root.flow?.supplementaryMessage ?? ""
                    wrapMode: Text.Wrap
                    font { family: Theme.ui; pixelSize: 13 }
                    color: root.flow?.supplementaryIsError ? Theme.accent : Theme.grey
                }

                Item { width: 1; height: 28 }

                Row {
                    spacing: 34
                    Lb {
                        text: "↵  authenticate"
                        color: field.text.length > 0 ? Theme.fg : Theme.grey
                        Behavior on color { ColorAnimation { duration: Theme.t / 2 } }
                        TapHandler { onTapped: root.submit() }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                    Lb {
                        text: "esc  cancel"
                        TapHandler { onTapped: root.cancel() }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
        }
    }
}
