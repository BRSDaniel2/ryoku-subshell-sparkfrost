import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../common"
import "../services"

// You, on the desktop: the banner and the portrait, nothing else. A press
// brings a drawer out from under them, as ice or ink, with your notes first;
// the buttons beside the portrait go to the news, GitHub and the sites you
// gave. Another press and it all draws back into the banner.
WidgetCard {
    id: root

    readonly property real face: 52
    readonly property real tallBanner: 196
    // The portrait stands on the edge the drawer comes out of.
    readonly property real over: root.face + 22
    rim: 24
    crown: root.flipped ? root.over : 22
    foot: root.flipped ? 22 : root.over
    head: 22 + root.tallBanner + root.over
    implicitWidth: 560 + 2 * root.rim
    tuck: root.over + root.gap - 20
    tall: 452
    seed: 0.29

    // It has words to type: the sheet may take the keyboard.
    readonly property bool types: root.page === "notes" || root.page === "sites"
    readonly property bool still: Notes.under || News.under
    readonly property var pages: ["notes", "news", "git", "sites"]
    // What the drawer shows on its way back.
    property string kept: "notes"
    onPageChanged: if (root.page !== "")
        root.kept = Settings.o.meLast = root.page
    function turn() {
        const first = Settings.o.meFirst === "last" ? Settings.o.meLast : Settings.o.meFirst;
        root.page = root.page !== "" ? "" : root.pages.includes(first) ? first : "notes";
    }
    onThereChanged: {
        News.hold(root, root.there);
        GitHub.hold(root, root.there);
    }
    Component.onDestruction: {
        News.hold(root, false);
        GitHub.hold(root, false);
    }

    readonly property var design: Frames.forCard(Settings.o.meFrame)
    inside: Component {
        ProfileDrawer {
            page: root.kept
            flipped: root.flipped
            face: root.face
            live: root.out
            onPicked: page => root.page = page
            onShut: root.page = ""
        }
    }

    dress: [
        Item {
            anchors.fill: parent
            ProfileBanner {
                anchors.fill: parent
                portraitUp: root.flipped
                fine: root.fine
                layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
                layer.textureSize: Qt.size(Math.ceil(width * root.fine), Math.ceil(height * root.fine))
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: cutting
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }
            }
            Shape {
                id: cutting
                anchors.fill: parent
                visible: false
                layer.enabled: true
                layer.textureSize: Qt.size(Math.ceil(width * root.fine), Math.ceil(height * root.fine))
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: "white"
                    PathSvg {
                        path: `M 14 0 H ${cutting.width} V ${cutting.height - 14} L ${cutting.width - 14} ${cutting.height} H 0 V 14 Z`
                    }
                }
            }
            MouseArea {
                id: press
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: Profile.name
                onClicked: root.turn()
            }
        },
        CardPortrait {
            x: parent.width / 2 - root.face
            y: (root.flipped ? 0 : parent.height) - root.face
            width: 2 * root.face
            height: 2 * root.face
            design: root.design
            name: Profile.name
            source: Profile.avatarUrl
            placed: Profile.avatarFrame
            onClicked: root.turn()
        },
        CardFrame {
            x: -room
            y: -room
            card: Qt.size(parent.width, parent.height)
            at: Qt.point(parent.width / 2, root.flipped ? 0 : parent.height)
            radius: root.face
            design: root.design
        }
    ]
}
