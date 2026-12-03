pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Keeps bin/bt-agent running so BlueZ has someone to ask when a device wants
// its pairing confirmed. Without it controllers, phones and most headsets fail
// with "Authentication Failed". setpriv takes the agent down with the shell.
Singleton {
  id: root

  Process {
    id: agent
    running: true
    command: ["setpriv", "--pdeathsig", "TERM", Quickshell.shellDir + "/bin/bt-agent"]
    stdout: SplitParser { onRead: line => console.info("bt-agent:", line) }
    stderr: SplitParser { onRead: line => console.warn("bt-agent:", line) }
    // Crashed or bluetoothd vanished for good: try again shortly.
    onExited: restart.start()
  }

  Timer {
    id: restart
    interval: 5000
    onTriggered: agent.running = true
  }
}
