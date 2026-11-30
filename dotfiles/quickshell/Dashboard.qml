import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

// Clock dropdown: profile, calendar, weather, system rings, lofi, pomodoro tasks
Rectangle {
    id: root
    property bool active: false
    property int calOff: 0
    signal closeRequested

    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July",
        "August", "September", "October", "November", "December"]
    readonly property var dayNames: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property string scripts: Quickshell.shellDir + "/scripts/"

    function run(cmd) {
        Quickshell.execDetached(cmd);
    }
    function runAndClose(cmd) {
        closeRequested();
        Quickshell.execDetached(cmd);
    }

    property int faceVersion: 0
    onActiveChanged: if (active) {
        calOff = 0;
        faceVersion++;
    }

    color: Qt.alpha(Theme.crust, 0.96)
    border.color: Theme.surface0
    radius: 20
    implicitWidth: layout.implicitWidth + 24
    implicitHeight: layout.implicitHeight + 24

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Poll { id: sys; command: [root.scripts + "sys"]; interval: 60000; active: root.active }
    Poll { id: weather; command: [root.scripts + "weather"]; interval: 1800000 }
    Poll { id: stats; command: [root.scripts + "stats"]; interval: 2000; active: root.active }
    Poll { id: lofi; command: [root.scripts + "lofi"]; interval: 1000; active: root.active }
    Poll { id: tasks; command: [root.scripts + "tasks"]; interval: 1000; active: root.active }

    // Monday-first weeks of the shown month, padded with adjacent-month days
    readonly property var month: {
        const t = clock.date;
        const first = new Date(t.getFullYear(), t.getMonth() + calOff, 1);
        const start = new Date(first.getFullYear(), first.getMonth(), 1 - (first.getDay() + 6) % 7);
        const days = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
            days.push({
                d: d.getDate(),
                other: d.getMonth() !== first.getMonth(),
                today: d.toDateString() === t.toDateString(),
                sun: d.getDay() === 0
            });
        }
        if (days.slice(35).every(x => x.other))
            days.length = 35;
        const title = monthNames[first.getMonth()] + (first.getFullYear() === t.getFullYear() ? "" : " " + first.getFullYear());
        return { title: title, days: days };
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // ---------- profile ----------
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 92
            radius: 14
            color: Theme.base
            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 14
                // ~/.face if set, else the Ubuntu glyph; click to choose a picture (scripts/avatar)
                ClippingRectangle {
                    implicitWidth: 64
                    implicitHeight: 64
                    radius: 32
                    color: Theme.surface0
                    T {
                        anchors.centerIn: parent
                        visible: face.status !== Image.Ready
                        text: "󰕈"
                        color: Theme.peach
                        font.pixelSize: 34
                    }
                    Image {
                        id: face
                        anchors.fill: parent
                        // the version query re-reads the file each time the dashboard opens
                        source: "file://" + Quickshell.env("HOME") + "/.face?v=" + root.faceVersion
                        sourceSize: Qt.size(128, 128)
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                        asynchronous: true
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: Qt.alpha(Theme.crust, 0.6)
                        opacity: avatarMa.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        T { anchors.centerIn: parent; text: "󰄀"; font.pixelSize: 20 }
                    }
                    MouseArea {
                        id: avatarMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.runAndClose([root.scripts + "avatar"])
                    }
                }
                ColumnLayout {
                    spacing: 2
                    T {
                        readonly property int h: clock.hours
                        text: h < 12 ? "good morning," : h < 18 ? "good afternoon," : "good evening,"
                        color: Theme.overlay0
                        font.pixelSize: 15
                    }
                    T { text: sys.json.user ?? ""; font.pixelSize: 26; font.bold: true }
                }
                Item { Layout.fillWidth: true }
                Repeater {
                    model: ["󰌢 " + (sys.json.host ?? ""), "󰔟 " + (sys.json.uptime ?? "")]
                    Rectangle {
                        required property string modelData
                        implicitWidth: chip.implicitWidth + 24
                        implicitHeight: 32
                        radius: 10
                        color: Theme.surface0
                        T { id: chip; anchors.centerIn: parent; text: modelData; color: Theme.subtext0; font.pixelSize: 14 }
                    }
                }
            }
        }

        RowLayout {
            spacing: 10

            // ---------- calendar ----------
            Card {
                id: calCard
                spacing: 4
                T { text: root.dayNames[clock.date.getDay()]; color: Theme.overlay0; font.pixelSize: 11 }
                T {
                    text: root.monthNames[clock.date.getMonth()] + " " + clock.date.getDate() + " " + clock.date.getFullYear()
                    font.pixelSize: 22
                    font.bold: true
                    Layout.bottomMargin: 6
                }
                RowLayout {
                    Layout.fillWidth: true
                    Btn { icon: "󰅁"; bg: "transparent"; hoverBg: Theme.surface0; fg: Theme.overlay0; onClicked: root.calOff-- }
                    T {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.month.title
                        font.pixelSize: 15
                        font.bold: true
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.calOff = 0 }
                    }
                    Btn { icon: "󰅂"; bg: "transparent"; hoverBg: Theme.surface0; fg: Theme.overlay0; onClicked: root.calOff++ }
                }
                Grid {
                    id: grid
                    readonly property real cell: (calCard.width - 28) / 7
                    columns: 7
                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                        T {
                            required property string modelData
                            width: grid.cell
                            height: 24
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            color: modelData === "Su" ? Theme.red : Theme.overlay0
                            font.pixelSize: 11
                        }
                    }
                    Repeater {
                        model: root.month.days
                        Item {
                            required property var modelData
                            width: grid.cell
                            height: 32
                            Rectangle {
                                anchors.centerIn: parent
                                width: 30
                                height: 30
                                radius: 15
                                color: modelData.today ? Theme.peach : "transparent"
                            }
                            T {
                                anchors.centerIn: parent
                                text: modelData.d
                                font.bold: modelData.today
                                color: modelData.today ? Theme.crust : modelData.other ? Theme.surface1
                                    : modelData.sun ? Theme.red : Theme.subtext0
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }

            ColumnLayout {
                spacing: 10
                Layout.fillHeight: true

                // ---------- weather ----------
                Card {
                    Layout.fillHeight: false
                    Head { icon: "󰖐"; title: "WEATHER"; accent: Theme.yellow; trailing: "󰍎 " + (weather.json.city ?? "") }
                    RowLayout {
                        spacing: 8
                        T { text: (weather.json.icon ?? "") + " " + (weather.json.temp ?? "--") + "°"; color: Theme.yellow; font.pixelSize: 26; font.bold: true }
                        T { text: weather.json.desc ?? "loading…"; color: Theme.overlay0; font.pixelSize: 11; Layout.alignment: Qt.AlignBottom }
                    }
                    Grid {
                        id: wgrid
                        columns: 3
                        rowSpacing: 6
                        Layout.fillWidth: true
                        Repeater {
                            model: [
                                ["󰔏", (weather.json.feels ?? "-") + "°", "feels"],
                                ["󰖎", (weather.json.humidity ?? "-") + "%", "humid"],
                                ["󰖝", (weather.json.wind ?? "-") + "", "km/h"],
                                ["󰖨", (weather.json.uv ?? "-") + "", "uv"],
                                ["󰖜", weather.json.sunrise ?? "-", "sunrise"],
                                ["󰖛", weather.json.sunset ?? "-", "sunset"]
                            ]
                            ColumnLayout {
                                required property var modelData
                                spacing: 0
                                width: wgrid.width / 3
                                T { text: modelData[0] + " " + modelData[1]; font.bold: true }
                                T { text: modelData[2]; color: Theme.overlay0; font.pixelSize: 11 }
                            }
                        }
                    }
                }

                // ---------- system ----------
                Card {
                    Head { icon: "󰍛"; title: "SYSTEM"; accent: Theme.peach; trailing: (stats.json.free ?? "-") + "G free" }
                    Row {
                        id: rings
                        Layout.fillWidth: true
                        Ring { width: rings.width / 4; value: stats.json.cpu ?? 0; label: "cpu"; accent: Theme.blue }
                        Ring { width: rings.width / 4; value: stats.json.ram ?? 0; label: "ram"; accent: Theme.green }
                        Ring { width: rings.width / 4; value: stats.json.gpu ?? 0; label: "gpu"; accent: Theme.mauve }
                        Ring { width: rings.width / 4; value: stats.json.disk ?? 0; label: "disk"; accent: Theme.peach }
                    }
                }
            }
        }

        RowLayout {
            spacing: 10

            // ---------- lofi ----------
            Card {
                spacing: 10
                Head { icon: "󰎈"; title: "LOFI"; accent: Theme.mauve }
                T {
                    Layout.fillWidth: true
                    text: lofi.json.state === "stop" || !lofi.json.state ? "not playing" : lofi.json.title
                    font.pixelSize: 15
                    font.bold: true
                    elide: Text.ElideRight
                }
                ListView {
                    id: tracks
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 140
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: lofi.json.tracks ?? []
                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool current: modelData === lofi.json.path
                        width: tracks.width
                        height: 26
                        radius: 8
                        color: tma.containsMouse ? Theme.surface0 : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }
                        T {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            verticalAlignment: Text.AlignVCenter
                            // file name without extension or a trailing [youtube-id]
                            text: (parent.current ? "󰎈  " : tma.containsMouse ? "󰐊  " : "󰝚  ")
                                + modelData.split("/").pop().replace(/\.[^.]+$/, "").replace(/\s*\[[^\]]+\]$/, "")
                            color: parent.current ? Theme.mauve : tma.containsMouse ? Theme.text : Theme.subtext0
                            font.pixelSize: 12
                            font.bold: parent.current
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: tma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.run(["lofi", "play", modelData])
                        }
                    }
                }
                RowLayout {
                    spacing: 6
                    Btn { icon: lofi.json.state === "play" ? "󰏤" : "󰐊"; onClicked: root.run(["lofi", "toggle"]) }
                    Btn { icon: "󰑖"; fg: lofi.json.loop ? Theme.mauve : Theme.text; onClicked: root.run(["lofi", "loop"]) }
                    Btn { icon: "󰓛"; onClicked: root.run(["lofi", "stop"]) }
                    Btn { icon: "󰲸"; onClicked: root.runAndClose(["float-term", "lofi-player", "lofi-player"]) }
                }
            }

            // ---------- tasks ----------
            Card {
                RowLayout {
                    Layout.fillWidth: true
                    T { text: "󰄲  TASKS"; color: Theme.green; font.pixelSize: 11; font.bold: true; font.letterSpacing: 2 }
                    Item { Layout.fillWidth: true }
                    T { text: (tasks.json.done ?? 0) + "/" + (tasks.json.total ?? 0) + " done"; color: Theme.overlay0; font.pixelSize: 11 }
                    Btn { icon: "󰲸"; bg: "transparent"; hoverBg: Theme.surface0; fg: Theme.overlay0; size: 13
                        onClicked: root.runAndClose(["float-term", "pomodoro-task", "pomodoro-task"]) }
                }
                RowLayout {
                    spacing: 10
                    Layout.fillWidth: true
                    T {
                        text: tasks.json.timer ?? "25:00"
                        font.pixelSize: 26
                        font.bold: true
                        color: tasks.json.mode === "break" ? Theme.teal : tasks.json.mode === "work" ? Theme.red : Theme.overlay0
                    }
                    T {
                        Layout.fillWidth: true
                        text: tasks.json.mode === "break" ? "break" : tasks.json.mode !== "work" ? "ready" : tasks.json.running ? "focus" : "paused"
                        color: Theme.overlay0
                        font.pixelSize: 11
                    }
                    Btn { visible: (tasks.json.mode ?? "idle") !== "idle"; icon: "󰓛"; bg: "transparent"; hoverBg: Theme.surface0; fg: Theme.overlay0
                        onClicked: root.run(["pomodoro-task", "stop"]) }
                    Btn { round: true; icon: tasks.json.running ? "󰏤" : "󰐊"; bg: Theme.green; hoverBg: Theme.teal; fg: Theme.crust; size: 16
                        onClicked: root.run(["pomodoro-task", "timer"]) }
                }
                Rectangle {
                    visible: (tasks.json.doing ?? "") !== ""
                    Layout.fillWidth: true
                    implicitHeight: 36
                    radius: 10
                    color: Theme.surface0
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 4
                        T { Layout.fillWidth: true; text: "󱎫  " + (tasks.json.doing ?? ""); color: Theme.green; font.bold: true; elide: Text.ElideRight }
                        Btn { icon: "󰄬"; bg: "transparent"; hoverBg: Theme.surface1; onClicked: root.run(["pomodoro-task", "done"]) }
                    }
                }
                ListView {
                    id: todo
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 140
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: tasks.json.next ?? []
                    delegate: Rectangle {
                        required property var modelData
                        width: todo.width
                        height: 28
                        radius: 8
                        color: ma.containsMouse ? Theme.surface0 : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }
                        T {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            verticalAlignment: Text.AlignVCenter
                            text: (ma.containsMouse ? "󰐊  " : "󰄱  ") + modelData.name
                            color: ma.containsMouse ? Theme.text : Theme.subtext0
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.run(["pomodoro-task", "start", String(modelData.i)])
                        }
                    }
                }
            }
        }
    }
}
