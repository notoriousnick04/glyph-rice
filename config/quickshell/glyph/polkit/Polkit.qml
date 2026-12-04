import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs
import qs.components

// polkit agent: replaces polkit-gnome. When a system action asks for auth (pkexec, nm, etc.)
// PolkitAgent gets a flow; we show a centered glyph modal. Exclusive keyboard — type password,
// Enter submits, Esc cancels. The shell owns the session agent, so no external polkit UI runs.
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
        color: Theme.scrim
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
            width: 560
            height: col.implicitHeight + 64
            radius: Theme.corner(36)
            color: Theme.s1
            border { width: 1; color: Theme.s2 }
            opacity: root.active ? 1 : 0
            scale: root.active ? 1 : 0.96
            Behavior on opacity { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
            Behavior on scale { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
            MouseArea { anchors.fill: parent } // don't dismiss through the card

            Column {
                id: col
                x: 32; y: 32
                width: parent.width - 64
                spacing: 18

                Row {
                    spacing: 14
                    Rectangle {
                        width: 44; height: 44; radius: 22
                        color: Theme.fade(Theme.accent, 0.18)
                        Icon { anchors.centerIn: parent; text: "\u{F033E}"; color: Theme.accent; font.pixelSize: 22 } // lock
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: col.width - 58
                        spacing: 4
                        Lb { text: "authentication required"; color: Theme.accent }
                        Text {
                            width: parent.width
                            text: root.flow?.message ?? "An application is requesting authentication."
                            wrapMode: Text.Wrap
                            font { family: Theme.ui; pixelSize: 20; weight: Font.Medium }
                            color: Theme.fg
                        }
                    }
                }

                Text {
                    visible: !!text
                    width: parent.width
                    text: root.flow?.actionId ?? ""
                    wrapMode: Text.WrapAnywhere
                    font { family: Theme.mono; pixelSize: 12 }
                    color: Theme.mute
                }

                Text {
                    visible: !!text
                    width: parent.width
                    text: {
                        const id = root.flow?.selectedIdentity;
                        if (!id) return "";
                        try { return id.toString ? id.toString() : String(id); } catch (e) { return ""; }
                    }
                    font { family: Theme.ui; pixelSize: 14 }
                    color: Theme.grey
                }

                Rectangle {
                    width: parent.width
                    height: 56
                    radius: Theme.corner(16)
                    color: Theme.s2
                    border { width: 1; color: root.fail ? Theme.accent : (field.activeFocus ? Theme.s3 : "transparent") }
                    Behavior on border.color { ColorAnimation { duration: Theme.t / 2 } }

                    Icon { id: keyIcon; x: 18; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0306}"; color: Theme.grey; font.pixelSize: 18 } // key
                    TextInput {
                        id: field
                        anchors { left: keyIcon.right; leftMargin: 14; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                        font { family: Theme.ui; pixelSize: 18 }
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
                            text: root.flow?.inputPrompt ?? "Password"
                            font: field.font
                            color: Theme.mute
                        }
                    }
                }

                Text {
                    visible: !!text
                    width: parent.width
                    text: root.flow?.supplementaryMessage ?? ""
                    wrapMode: Text.Wrap
                    font { family: Theme.ui; pixelSize: 13 }
                    color: root.flow?.supplementaryIsError ? Theme.accent : Theme.grey
                }

                Row {
                    anchors.right: parent.right
                    spacing: 10
                    Rectangle {
                        width: cancelLb.implicitWidth + 36; height: 40; radius: 20
                        color: cancelTap.pressed ? Theme.s3 : Theme.s2
                        Lb { id: cancelLb; anchors.centerIn: parent; text: "cancel"; color: Theme.grey }
                        TapHandler { id: cancelTap; onTapped: root.cancel() }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                    Rectangle {
                        width: authLb.implicitWidth + 36; height: 40; radius: 20
                        color: authTap.pressed ? Theme.fade(Theme.accent, 0.75) : Theme.accent
                        Lb { id: authLb; anchors.centerIn: parent; text: "authenticate"; color: Theme.ink }
                        TapHandler { id: authTap; onTapped: root.submit() }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
        }
    }
}
