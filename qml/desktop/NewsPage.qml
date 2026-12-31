import QtQuick
import "../common"
import "../services"

// The news in the banner's drawer: all that is read, or (`mine`) only the
// sites you gave, with a field for one more: any page's address will do.
Item {
    id: root

    property bool mine: false
    property string from: ""
    property double seenBefore: 0
    Component.onCompleted: {
        root.seenBefore = News.seenAt;
        if (!root.mine)
            News.seen();
    }
    readonly property bool known: root.from === "" || (root.mine ? News.sites.some(s => s.url === root.from) : News.items.some(i => i.key === root.from))
    readonly property string at: root.known ? root.from : ""
    readonly property var items: root.mine ? News.ofSite(root.at) : News.items.filter(i => root.at === "" || i.key === root.at)

    PageChips {
        id: chips
        visible: root.mine ? News.sites.length > 0 : News.items.length > 0
        width: parent.width
        chosen: root.at
        onPicked: key => {
            root.from = key;
            list.top();
        }
        onDropped: key => News.dropSite(key)
        chips: [
            {
                key: "",
                label: I18n.t("nwEvery")
            }
        ].concat(root.mine ? News.sites.map(s => ({
                    key: s.url,
                    icon: News.how(s.url) === "none" ? "warning" : "",
                    label: s.name,
                    drop: true
                })) : News.items.filter((i, at, all) => all.findIndex(o => o.key === i.key) === at).map(i => ({
                    key: i.key,
                    label: i.from
                })))
    }
    PageList {
        id: list
        y: chips.visible ? 42 : 0
        width: parent.width
        height: parent.height - y - (root.mine ? 44 : 0)
        blank: root.mine ? News.sites.length === 0 ? I18n.t("meSitesHint") : root.at !== "" && News.how(root.at) === "none" ? I18n.t("meSiteNone") : I18n.t("nwReading") : I18n.t(News.asked.length === 0 && !News.withGit ? "nwNoFeeds" : News.busy ? "nwReading" : "nwNone")
        rows: root.items.map(i => ({
                    icon: i.key === "github" ? "bell" : "news",
                    title: i.title,
                    sub: i.about,
                    meta: i.from + (i.when > 0 ? "   " + GitHub.ago(new Date(i.when).toISOString()) : ""),
                    mark: i.when > root.seenBefore,
                    url: i.url,
                    deeds: i.url === "" ? [] : [
                        {
                            icon: "copy",
                            label: I18n.t("meCopyLink"),
                            copy: i.url
                        },
                        {
                            icon: "note",
                            label: I18n.t("meToNotes"),
                            note: i.title + "\n" + i.url
                        }
                    ]
                }))
        onPicked: row => News.open(row.url)
        onDone: deed => {
            if (deed.copy)
                GitHub.copy(deed.copy);
            else if (deed.note) {
                const id = Notes.add();
                if (id === "")
                    return;
                Notes.change(id, {
                    text: deed.note
                });
                Notes.tell("meNoted");
            }
        }
    }
    Row {
        visible: root.mine
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        Field {
            id: address
            width: 330
            placeholderText: I18n.t("meSiteField")
            onAccepted: add.clicked()
            // A drag here chooses words, and does not carry the widget away.
            HoverHandler {
                onHoveredChanged: News.under = hovered
            }
            Component.onDestruction: News.under = false
        }
        Btn {
            id: add
            ends: false
            enabledState: News.valid(address.text) && News.sites.length < News.mostSites
            text: I18n.t("add")
            onClicked: {
                const u = News.addSite(address.text);
                if (u === "")
                    return;
                address.text = "";
                root.from = u;
            }
        }
    }
    PageSay {
        anchors.bottomMargin: root.mine ? 44 : 0
    }
}
