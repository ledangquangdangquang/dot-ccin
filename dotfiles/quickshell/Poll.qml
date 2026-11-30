import QtQuick
import Quickshell.Io

// Runs `command` every `interval` ms while `active` and parses its stdout as JSON into `json`
Process {
    id: p
    property var json: ({})
    property string raw: ""
    property int interval: 2000
    property bool active: true

    property Timer ticker: Timer {
        interval: p.interval
        repeat: true
        running: p.active
        triggeredOnStart: true
        onTriggered: p.running = true
    }

    stdout: StdioCollector {
        onStreamFinished: {
            // unchanged output: keep the old object so views (track list hover/scroll) aren't rebuilt
            if (text === p.raw)
                return;
            p.raw = text;
            try {
                p.json = JSON.parse(text);
            } catch (e) {}
        }
    }
}
