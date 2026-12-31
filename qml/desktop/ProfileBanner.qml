import QtQuick
import "../common"
import "../services"

// The banner lying down: the picture set here or the profile's own, with the
// effect chosen for it; with none, the place the clock lives in.
Item {
    id: root

    property bool portraitUp: false
    property real fine: 1
    readonly property bool own: Settings.o.meBanner !== ""
    readonly property string source: root.own ? Profile.expand(Settings.o.meBanner) : Profile.bannerUrl
    // A file that is gone or no picture: the sky, as with none.
    property string broken: ""
    readonly property bool shows: root.source !== "" && root.source !== root.broken
    readonly property bool engraved: Settings.o.bannerFx === "engrave" && root.shows

    Loader {
        anchors.fill: parent
        active: !root.shows
        sourceComponent: SkyScene {
            laid: true
            fine: root.fine
            day: root.portraitUp ? 0 : 1
            place: Qt.resolvedUrl("../shaders/deskbanner.frag.qsb")
        }
    }
    Pulse {
        id: drift
        anchors.fill: parent
        want: root.shows && Settings.o.bannerFx !== "none"
    }
    Item {
        anchors.fill: parent
        visible: root.shows
        layer.enabled: root.engraved
        layer.mipmap: true
        layer.smooth: true
        layer.effect: ShaderEffect {
            property var source
            readonly property vector2d size: Qt.vector2d(root.width, root.height)
            readonly property vector4d lens: Qt.vector4d(-99, -99, 0, 0)
            readonly property real amount: Settings.o.bannerFxAmount / 100
            readonly property real t: drift.t
            readonly property real cut: 1
            readonly property real leg: 0
            readonly property color ink: "#CDC4BA"
            readonly property color accent: Theme.accent
            fragmentShader: Qt.resolvedUrl("../shaders/engraving.frag.qsb")
        }
        Rectangle {
            anchors.fill: parent
            color: Theme.deepest
        }
        FramedArt {
            anchors.fill: parent
            source: root.source
            onFailedChanged: if (failed)
                root.broken = root.source
            play: Theme.live && !ShellState.covered
            // Arranged for a tall arch: of that, only its middle is kept.
            frame: ({
                    x: root.own ? 0.5 : Profile.bannerFrame.x,
                    y: Settings.o.meBannerY / 100,
                    zoom: 1,
                    flip: !root.own && Profile.bannerFrame.flip === true
                })
        }
    }
    ShaderEffect {
        anchors.fill: parent
        visible: root.shows && (kind > 0 || shade > 0)
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property real kind: root.engraved ? 0 : Math.max(0, Profile.veils.indexOf(Settings.o.bannerFx))
        readonly property real amount: Settings.o.bannerFxAmount / 100
        readonly property real shade: Settings.o.bannerShade / 100
        readonly property real t: drift.t
        readonly property color tint: Theme.rawAccent
        readonly property vector4d shift: Theme.shift
        fragmentShader: Qt.resolvedUrl("../shaders/veil.frag.qsb")
    }
}
