pragma ComponentBehavior: Bound

import QtQuick
import "../common"
import "../services"
import "../desktop"

// Settings → On screen: what stands on the desktop, and the player that comes
// over everything. All of it is off until turned on here.
SettingsPage {
    id: root

    property real rowDelay: 0
    pageKey: "desk"
    title: I18n.t("tab_desk")
    desc: I18n.t("deskPageDesc")
    kana: "机"

    function flip(list, key, on) {
        const rest = Array.from(list).filter(k => k !== key);
        return on ? rest.concat([key]) : rest;
    }

    SettingsSection {
        key: "secDesk"

        // Each one as it is, small: a press puts it on the desktop.
        DeskCards {
            width: parent.width
        }
        SettingRow {
            off: !Settings.o.wgClock
            index: 0
            baseDelay: root.rowDelay
            key: "wgClockShape"
            desc: I18n.t("wgClockShapeDesc")
            ClockShapes {}
        }
        SettingRow {
            index: 1
            baseDelay: root.rowDelay
            key: "wgSize"
            desc: I18n.t("wgSizeDesc")
            ValueSlider {
                from: 70
                to: 160
                step: 5
                value: Settings.o.wgSize
                unit: "%"
                label: I18n.t("wgSize")
                onMoved: v => Settings.o.wgSize = v
            }
        }
        SettingRow {
            index: 2
            baseDelay: root.rowDelay
            last: true
            key: "wgHome"
            desc: I18n.t("wgHomeDesc")
            Btn {
                ends: false
                enabledState: Settings.o.wgClockAt !== "" || Settings.o.wgGitAt !== "" || Settings.o.wgNewsAt !== "" || Settings.o.wgMeAt !== ""
                text: I18n.t("wgHomeDo")
                onClicked: {
                    Settings.o.wgClockAt = "";
                    Settings.o.wgGitAt = "";
                    Settings.o.wgNewsAt = "";
                    Settings.o.wgMeAt = "";
                }
            }
        }
    }

    SettingsSection {
        key: "secMe"

        SettingRow {
            index: 0
            baseDelay: root.rowDelay
            key: "meBanner"
            desc: I18n.t("meBannerDesc")
            ImagePick {
                value: Settings.o.meBanner
                placeholder: I18n.t("meBannerHint")
                onPicked: path => Settings.o.meBanner = path.trim()
            }
        }
        SettingRow {
            off: Settings.o.meBanner === "" && Settings.o.banner === ""
            index: 1
            baseDelay: root.rowDelay
            key: "meBannerY"
            desc: I18n.t("meBannerYDesc")
            ValueSlider {
                from: 0
                to: 100
                step: 5
                value: Settings.o.meBannerY
                unit: "%"
                label: I18n.t("meBannerY")
                onMoved: v => Settings.o.meBannerY = v
            }
        }
        SettingRow {
            index: 2
            baseDelay: root.rowDelay
            key: "meFirst"
            desc: I18n.t("meFirstDesc")
            Seg {
                label: I18n.t("meFirst")
                options: [["notes", I18n.t("me_notes")], ["news", I18n.t("me_news")], ["git", "GitHub"], ["sites", I18n.t("me_sites")], ["last", I18n.t("meLast")]].map(o => ({
                            label: o[1],
                            value: o[0]
                        }))
                current: Settings.o.meFirst
                onPicked: v => Settings.o.meFirst = v
            }
        }
        SettingRow {
            index: 3
            baseDelay: root.rowDelay
            last: true
            key: "meFrame"
            desc: I18n.t("meFrameDesc")
            GitFrames {
                key: "meFrame"
            }
        }
    }

    SettingsSection {
        key: "secGit"

        SettingRow {
            index: 0
            baseDelay: root.rowDelay
            key: "ghName"
            desc: GitHub.way === "gh" ? I18n.t("ghByGh").replace("%1", GitHub.login) : I18n.t("ghNameDesc")
            Column {
                spacing: 10
                GitHubLink {
                    visible: GitHub.way !== "gh"
                    bare: true
                    width: 330
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    Field {
                        id: who
                        width: 190
                        visible: GitHub.way !== "gh"
                        text: Settings.o.ghName
                        placeholderText: I18n.t("ghNameHint")
                        onAccepted: Settings.o.ghName = who.text.trim()
                        onActiveFocusChanged: if (!who.activeFocus)
                            Settings.o.ghName = who.text.trim()
                    }
                    Btn {
                        ends: false
                        enabledState: GitHub.wanted && !GitHub.busy
                        text: I18n.t(GitHub.busy ? "ghReadingShort" : "ghAgain")
                        onClicked: GitHub.refresh()
                    }
                }
            }
        }
        SettingRow {
            index: 1
            baseDelay: root.rowDelay
            key: "ghPic"
            desc: I18n.t("ghPicDesc")
            ImagePick {
                value: Settings.o.ghPic
                placeholder: I18n.t("ghPicHint")
                onPicked: path => Settings.o.ghPic = path.trim()
            }
        }
        SettingRow {
            index: 2
            baseDelay: root.rowDelay
            last: true
            key: "ghFrame"
            desc: I18n.t("ghFrameDesc")
            GitFrames {}
        }
    }

    SettingsSection {
        key: "secNews"

        SettingRow {
            index: 0
            baseDelay: root.rowDelay
            key: "newsFrom"
            desc: I18n.t("newsFromDesc")
            Flow {
                width: 300
                spacing: 6
                layoutDirection: Qt.RightToLeft
                Repeater {
                    model: News.feeds
                    delegate: Btn {
                        required property var modelData
                        readonly property bool kept: Array.from(Settings.o.newsFrom).includes(modelData.id)
                        ends: false
                        text: modelData.name
                        selected: kept
                        onClicked: Settings.o.newsFrom = root.flip(Settings.o.newsFrom, modelData.id, !kept)
                    }
                }
            }
        }
        SettingRow {
            index: 1
            baseDelay: root.rowDelay
            last: true
            key: "newsOwn"
            desc: I18n.t("newsOwnDesc")
            Column {
                spacing: 6
                Repeater {
                    model: Settings.o.newsOwn
                    delegate: Row {
                        id: own
                        required property string modelData
                        required property int index
                        spacing: 6
                        Txt {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 300
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideMiddle
                            text: own.modelData.replace(/^https:\/\//, "")
                            color: Theme.text2
                        }
                        IconBtn {
                            icon: "trash"
                            iconSize: 16
                            label: I18n.t("remove")
                            onClicked: Settings.o.newsOwn = Array.from(Settings.o.newsOwn).filter((u, i) => i !== own.index)
                        }
                    }
                }
                Row {
                    visible: News.sites.length < News.mostSites
                    spacing: 6
                    Field {
                        id: address
                        width: 250
                        placeholderText: "https://…"
                        onAccepted: adding.clicked()
                    }
                    Btn {
                        id: adding
                        ends: false
                        enabledState: News.valid(address.text)
                        text: I18n.t("add")
                        onClicked: {
                            if (News.addSite(address.text) !== "")
                                address.text = "";
                        }
                    }
                }
            }
        }
    }

    SettingsSection {
        key: "secPlayer"

        SettingRow {
            index: 0
            baseDelay: root.rowDelay
            key: "mpOn"
            desc: I18n.t("mpOnDesc")
            Row {
                spacing: 10
                Btn {
                    ends: false
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Settings.o.mpOn
                    text: I18n.t("mpTry")
                    onClicked: MiniPlayer.run("toggle")
                }
                OnOff {
                    current: Settings.o.mpOn
                    onPicked: v => {
                        Settings.o.mpOn = v;
                        MiniPlayer.arm(v);
                    }
                }
            }
        }
        SettingRow {
            off: !Settings.o.mpOn
            index: 1
            baseDelay: root.rowDelay
            key: "mpButtons"
            desc: I18n.t("mpButtonsDesc")
            Row {
                spacing: 6
                Repeater {
                    model: [["shuffle", "shuffle", "shuffle"], ["loop", "repeat", "repeat"], ["volume", "volume", "mpVolume"], ["players", "app", "mpPlayers"]]
                    delegate: IconBtn {
                        id: choice
                        required property var modelData
                        readonly property bool kept: Array.from(Settings.o.mpButtons).includes(choice.modelData[0])
                        icon: choice.modelData[1]
                        label: I18n.t(choice.modelData[2])
                        active: choice.kept
                        opacity: choice.kept ? 1 : 0.45
                        onClicked: Settings.o.mpButtons = root.flip(Settings.o.mpButtons, choice.modelData[0], !choice.kept)
                    }
                }
            }
        }
        SettingRow {
            off: !Settings.o.mpOn
            index: 2
            baseDelay: root.rowDelay
            key: "mpSide"
            desc: I18n.t("mpSideDesc")
            Seg {
                label: I18n.t("mpSide")
                options: [["left", "dkLeft"], ["right", "dkRight"]].map(o => ({
                            label: I18n.t(o[1]),
                            value: o[0]
                        }))
                current: Settings.o.mpSide
                onPicked: v => Settings.o.mpSide = v
            }
        }
        SettingRow {
            off: !Settings.o.mpOn
            index: 3
            baseDelay: root.rowDelay
            key: "mpStay"
            desc: I18n.t("mpStayDesc")
            Seg {
                label: I18n.t("mpStay")
                options: [[3, "3 s"], [6, "6 s"], [12, "12 s"], [0, I18n.t("mpStays")]].map(o => ({
                            label: o[1],
                            value: o[0]
                        }))
                current: Settings.o.mpStay
                onPicked: v => Settings.o.mpStay = v
            }
        }
        SettingRow {
            off: !Settings.o.mpOn
            index: 4
            baseDelay: root.rowDelay
            key: "mpSong"
            desc: I18n.t("mpSongDesc")
            OnOff {
                current: Settings.o.mpSong
                onPicked: v => Settings.o.mpSong = v
            }
        }
        SettingRow {
            off: !Settings.o.mpOn
            index: 5
            baseDelay: root.rowDelay
            last: true
            key: "mpKeys"
            desc: I18n.t(MiniPlayer.binds ? "mpKeysDesc" : "mpKeysOwn")
            Column {
                spacing: 6
                Repeater {
                    model: MiniPlayer.deeds
                    delegate: KeyRow {
                        required property string modelData
                        what: modelData
                    }
                }
            }
        }
    }
}
