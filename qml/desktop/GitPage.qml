import QtQuick
import "../common"
import "../services"

// GitHub in the banner's drawer: the year in squares and its lists; not
// linked yet, the way to link it.
Item {
    id: root

    readonly property bool linking: GitHub.link !== "" || GitHub.way === "none"
    property string page: GitHub.way === "gh" ? "you" : "projects"

    GitRows {
        id: lines
        page: root.page
    }
    Loader {
        active: root.linking
        anchors.centerIn: parent
        width: parent.width - 60
        sourceComponent: GitHubLink {}
    }
    YearSquares {
        id: year
        visible: !root.linking
        width: parent.width
        days: GitHub.days
        enabled: false
    }
    PageChips {
        visible: !root.linking
        y: 108
        width: parent.width
        chosen: root.page
        chips: lines.pages.map(p => Object.assign({}, p, {
                    icon: ""
                }))
        onPicked: key => {
            root.page = key;
            list.top();
        }
    }
    PageList {
        id: list
        visible: !root.linking
        y: 150
        width: parent.width
        height: parent.height - y
        blank: GitHub.ready ? lines.blank : I18n.t(GitHub.error !== "" ? "ghOffline" : "ghReading")
        rows: lines.rows
        onPicked: row => lines.pick(row)
        onDone: deed => lines.done(deed)
    }
}
