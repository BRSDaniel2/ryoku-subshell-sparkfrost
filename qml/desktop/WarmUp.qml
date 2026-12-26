import QtQuick
import Quickshell
import Quickshell.Io
import "../common"
import "../services"

// After an install, an update or a new graphics driver, has every shader
// built once, by a program apart (warm.qml), soon after the shell starts: the
// lock screen, the settings, and the panels from the next start on, then do
// not wait for the driver. Once done it is noted, and nothing starts until one of the
// three changes.
Scope {
    id: root

    property bool due: true

    // Not while a game has the card.
    Timer {
        interval: 3000
        running: root.due && !ShellState.quiet
        onTriggered: {
            root.due = false;
            job.running = true;
        }
    }
    Process {
        id: job
        command: Session.clean(["sh", "-c", root.script, "sh", String(Qt.resolvedUrl("..")).replace("file://", "").replace(/\/$/, ""), Updates.version])
    }
    readonly property string script: `
        mark="\${XDG_CACHE_HOME:-$HOME/.cache}/sparkfrost/shaders"
        key="$2 $(uname -r) $(cat /sys/module/nvidia/version 2>/dev/null)"
        [ "$(cat "$mark" 2>/dev/null)" = "$key" ] && exit 0
        qs=$(command -v qs || command -v quickshell) || exit 0
        # One with a vertex shader of its own needs its pair.
        all=$(ls "$1"/shaders/*.frag.qsb | while read -r f; do [ -e "\${f%.frag.qsb}.vert.qsb" ] || echo "$f"; done)
        # What was built is kept when the program ends: the slow ones, first.
        for WARM in "$(echo "$all" | grep '/tag[0-9]')" "$(echo "$all" | grep -v '/tag[0-9]')"; do
            export WARM
            nice -n 10 timeout 120 "$qs" -p "$1/desktop/warm.qml" >/dev/null 2>&1 || exit 0
        done
        mkdir -p "\${mark%/*}" && echo "$key" > "$mark"`
}
