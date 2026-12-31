pragma ComponentBehavior: Bound

import QtQuick
import "../common"

// The small buttons over a page's list, one of them chosen, in the middle;
// more than fit run sideways under the wheel.
// [{ key, label, icon, count, mark, drop }]: `drop` can be taken away.
Flickable {
    id: root

    property var chips: []
    property string chosen: ""
    signal picked(string key)
    signal dropped(string key)

    height: 34
    contentWidth: Math.max(root.width, line.width)
    contentHeight: root.height
    boundsBehavior: Flickable.StopAtBounds
    clip: line.width > root.width
    Behavior on contentX {
        enabled: Theme.k > 0 && !root.moving
        NumberAnimation {
            duration: Theme.t200
            easing.type: Easing.OutCubic
        }
    }
    // The chosen one is always in sight.
    property real from: 0
    // Where it is on its way to: quick turns of the wheel add up.
    property real goal: 0
    function go(x) {
        root.goal = Math.max(0, Math.min(Math.max(0, line.width - root.width), x));
        root.contentX = root.goal;
    }
    onMovementEnded: root.goal = root.contentX
    property real to: 0
    function show() {
        root.go(root.from < root.goal ? root.from - 20 : root.to > root.goal + root.width ? root.to - root.width : root.goal);
    }
    onFromChanged: Qt.callLater(root.show)
    onToChanged: Qt.callLater(root.show)
    WheelHandler {
        enabled: line.width > root.width
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: w => {
            const d = w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            root.go(root.goal - d);
        }
    }
    Row {
        id: line
        x: Math.max(0, (root.width - width) / 2)
        y: 2
        spacing: 7
        Repeater {
            model: root.chips.length
            delegate: Row {
                id: chip
                required property int index
                readonly property var it: root.chips[chip.index] ?? ({})
                readonly property bool on: chip.it.key === root.chosen
                spacing: 0
                Binding {
                    when: chip.on
                    target: root
                    property: "from"
                    value: chip.x
                    restoreMode: Binding.RestoreNone
                }
                Binding {
                    when: chip.on
                    target: root
                    property: "to"
                    value: chip.x + chip.width
                    restoreMode: Binding.RestoreNone
                }
                WidgetTab {
                    icon: chip.it.icon ?? ""
                    label: chip.it.label ?? ""
                    count: chip.it.count ?? 0
                    most: chip.it.most ?? 99
                    mark: chip.it.mark ?? false
                    on: chip.on
                    longest: 150
                    onClicked: root.picked(chip.it.key)
                }
                GlyphBtn {
                    visible: chip.on && (chip.it.drop ?? false)
                    icon: "trash"
                    iconSize: 14
                    label: I18n.t("remove")
                    onClicked: root.dropped(chip.it.key)
                }
            }
        }
    }
}
