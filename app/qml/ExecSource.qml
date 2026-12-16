import QtQuick
import org.kde.plasma.plasma5support as P5Support

// One-shot shell command through the executable data source.
// Used only for values ksystemstats does not expose (nvidia-smi, df, ip).
P5Support.DataSource {
    id: exec

    engine: "executable"
    connectedSources: []

    property string command: ""
    property bool running: false
    property string output: ""
    property string errorOutput: ""
    property int exitCode: -1
    property string _buffer: ""

    signal finished(string output, string errorOutput, int exitCode)

    onNewData: function (source, data) {
        if (source !== command) {
            return
        }
        if (data.stdout !== undefined) {
            _buffer += data.stdout
        }
        // The executable engine may deliver stdout in several chunks;
        // the exit code marks the end of the command.
        if (data["exit code"] === undefined) {
            return
        }
        output = _buffer
        _buffer = ""
        errorOutput = data.stderr !== undefined ? data.stderr : ""
        exitCode = data["exit code"]
        disconnectSource(source)
        running = false
        finished(output, errorOutput, exitCode)
    }

    function run(cmd) {
        if (running || cmd.length === 0) {
            return
        }
        command = cmd
        running = true
        connectSource(cmd)
    }
}
