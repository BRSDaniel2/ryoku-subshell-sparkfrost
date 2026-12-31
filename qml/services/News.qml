pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../common"
import "NewsRead.js" as Read

// The news on the desktop: the feeds chosen in Settings, read from their own
// sites every half an hour while the news are on the screen and at no other
// time. Nothing about you goes with the question.
Singleton {
    id: root

    readonly property var feeds: [
        {
            id: "ryoku",
            name: "Ryoku",
            url: "https://github.com/Ryoku-dev/ryoku/releases.atom"
        },
        {
            id: "github",
            name: "GitHub",
            url: ""
        },
        {
            id: "gaming",
            name: "GamingOnLinux",
            url: "https://www.gamingonlinux.com/article_rss.php"
        },
        {
            id: "phoronix",
            name: "Phoronix",
            url: "https://www.phoronix.com/rss.php"
        },
        {
            id: "arch",
            name: "Arch Linux",
            url: "https://archlinux.org/feeds/news/"
        }
    ]
    readonly property bool wanted: root.holders.length > 0 && !ShellState.retired
    property var holders: []
    // The pointer is on the field for a new site.
    property bool under: false
    function hold(who, on) {
        const others = root.holders.filter(h => h !== who);
        root.holders = on ? others.concat([who]) : others;
    }
    readonly property bool withGit: Settings.o.newsFrom.includes("github")
    readonly property bool gitting: root.wanted && root.withGit
    onGittingChanged: GitHub.hold(root, root.gitting)

    // address → { items, name }
    property var got: ({})
    readonly property var asked: root.feeds.filter(f => f.url !== "" && Settings.o.newsFrom.includes(f.id)).map(f => ({
                name: f.name,
                url: f.url
            })).concat(root.sites)
    // Your own: any page's address; where its news are is found by itself.
    readonly property var sites: Array.from(Settings.o.newsOwn).map(u => Read.page(u)).filter(u => u !== "").slice(0, root.mostSites).map(u => ({
                name: Read.host(u) === "github.com" || Read.host(u) === "reddit.com" ? u.split("/").filter(p => p !== "").slice(-1)[0] : root.got[u]?.name || Read.host(u),
                url: u
            }))
    readonly property int mostSites: 12
    // What one of them has, newest first; "" is all of them.
    function ofSite(url) {
        return Read.woven(root.sites.filter(s => url === "" || s.url === url).map(s => (root.got[s.url]?.items ?? []).map(i => Object.assign({}, i, {
                        key: s.url,
                        from: s.name
                    }))));
    }
    // "reading", "none" or "good".
    function how(url) {
        return (root.got[url]?.items ?? []).length > 0 ? "good" : root.missed.includes(url) ? "none" : "reading";
    }
    function addSite(text) {
        const u = Read.typed(text), own = Array.from(Settings.o.newsOwn);
        if (u === "" || own.length >= root.mostSites && !own.includes(u))
            return "";
        if (!own.includes(u))
            Settings.o.newsOwn = own.concat([u]);
        // At once, before any other.
        root.missed = root.missed.filter(m => m !== u);
        if (!root.got[u] && u !== root.asking)
            root.queue = [u].concat(root.queue.filter(q => q !== u));
        Qt.callLater(root.go);
        return u;
    }
    function dropSite(url) {
        Settings.o.newsOwn = Array.from(Settings.o.newsOwn).filter(u => Read.page(u) !== url);
        root.queue = root.queue.filter(u => u !== url);
    }
    // On stream your own GitHub is nobody's news.
    readonly property var items: Read.woven(root.asked.map(f => (root.got[f.url]?.items ?? []).map(i => Object.assign({}, i, {
                    key: f.url,
                    from: f.name
                }))).concat([!root.withGit || Privacy.on ? [] : GitHub.news.map(n => ({
                    key: "github",
                    from: "GitHub",
                    title: n.title,
                    about: n.place,
                    url: n.url,
                    when: Date.parse(n.when) || 0
                }))]))
    readonly property bool busy: root.queue.length > 0 || root.asking !== ""
    property var missed: []
    property int tries: 0
    property double triedAt: 0
    // Which one the card shows (NewsFace).
    property int at: 0
    readonly property bool ready: root.items.length > 0

    // What came since you last looked at the whole list.
    property double seenAt: Date.now() - 6 * 3600 * 1000
    readonly property int fresh: root.items.filter(i => i.when > root.seenAt).length
    function seen() {
        root.seenAt = Date.now();
    }

    property double askedAt: 0
    property var queue: []
    readonly property string which: root.asked.map(f => f.url).join("\n")
    onWhichChanged: if (root.wanted)
        settle.restart()
    onWantedChanged: if (root.wanted && Date.now() - root.askedAt > 900000)
        settle.restart()
    Timer {
        id: settle
        interval: 2000
        onTriggered: {
            if (Date.now() - root.askedAt > 900000)
                return root.refresh();
            // One more was chosen: only that one is asked.
            root.queue = root.queue.concat(root.asked.map(f => f.url).filter(u => !root.got[u] && !root.missed.includes(u) && !root.queue.includes(u) && u !== root.asking));
            root.go();
        }
    }
    Timer {
        interval: 60000
        repeat: true
        running: root.wanted && !ShellState.quiet && !ShellState.covered
        onTriggered: {
            if (Date.now() - root.askedAt > 1800000)
                root.refresh();
            else if (root.missed.length > 0 && Date.now() - root.triedAt > 180000 * Math.pow(2, root.tries))
                root.again();
        }
    }
    // Only those that did not answer, and each time after a longer while.
    function again() {
        root.triedAt = Date.now();
        root.tries++;
        root.queue = root.missed.filter(u => root.asked.some(f => f.url === u));
        root.missed = [];
        root.go();
    }
    function refresh() {
        if (!root.wanted)
            return;
        root.askedAt = root.triedAt = Date.now();
        root.tries = 0;
        root.missed = [];
        root.queue = root.asked.map(f => f.url);
        root.go();
    }
    // Where the news of an address turned out to be: { url, page } with `page`
    // for one that has only its headings.
    property var ways: ({})
    // The one being asked, until it is known or given up.
    property string asking: ""
    // One after another.
    function go() {
        if (root.asking !== "" || root.queue.length === 0)
            return;
        const url = root.queue[0], way = root.ways[url];
        root.queue = root.queue.slice(1);
        root.asking = url;
        root.ask(url, way ? way.url : Read.known(url) || url, way ? [] : null, way?.page ?? false, []);
    }
    // `next`: where else to look, null while that is not known; `spare`: the
    // headings of the page itself, if nothing better comes.
    function ask(url, asked, next, asPage, spare) {
        root.fetched(asked, 5, (text, from) => {
            const items = asPage ? Read.headings(text, from) : Read.read(text, "");
            if (items.length > 0)
                return root.keep(url, items, asPage ? "" : Read.titleOf(text), asked, asPage);
            const own = root.sites.some(s => s.url === url), first = next === null;
            if (first && own) {
                const feed = text === "" ? "" : Read.feedOf(text, from);
                // Its own address again would be asked without end.
                next = (feed !== "" && feed !== from && feed !== url ? [feed] : []).concat(asked !== url ? [url] : Read.guesses(url));
                spare = asked === url ? Read.headings(text, from) : [];
            }
            if (next !== null && next.length > 0)
                return Qt.callLater(root.ask, url, next[0], next[0] === url && asked !== url ? null : next.slice(1), false, spare);
            if (spare.length > 0)
                return root.keep(url, spare, "", url, true);
            const w = Object.assign({}, root.ways);
            delete w[url];
            root.ways = w;
            root.missed = root.missed.concat([url]);
            root.next();
        });
    }
    // A page's text and the address it was at in the end. Each step it is sent
    // on to must be out on the web too, or on the same machine.
    function fetched(from, hops, then) {
        fetch.run(["curl", "-sf", "--proto", "=https", "--max-time", "12", "--max-filesize", "3000000", "-A", "Mozilla/5.0 (compatible; feed reader)", "-w", "\n%{redirect_url}", from], text => {
            const all = String(text ?? ""), end = all.lastIndexOf("\n"), on = all.slice(end + 1).trim();
            if (end < 0 || on === "")
                return then(all.slice(0, Math.max(0, end)), from);
            const to = Read.host(on) === Read.host(from) ? Read.page(on) : Read.outside(on);
            if (to === "" || hops <= 0)
                return then("", from);
            Qt.callLater(root.fetched, to, hops - 1, then);
        });
    }
    function keep(url, items, name, from, asPage) {
        const g = Object.assign({}, root.got), w = Object.assign({}, root.ways);
        g[url] = {
            items: items,
            name: name
        };
        w[url] = {
            url: from,
            page: asPage
        };
        root.got = g;
        root.ways = w;
        root.next();
    }
    Cmd {
        id: fetch
    }
    // This address is done with; the next one.
    function next() {
        root.asking = "";
        Qt.callLater(root.go);
    }
    function open(url) {
        const u = Read.page(url);
        if (u !== "")
            Qt.openUrlExternally(u);
    }
    function valid(url) {
        return Read.typed(url) !== "";
    }
}
