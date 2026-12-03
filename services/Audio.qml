pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Default output and input, the devices they can be switched to, and the
// apps playing sound.
Singleton {
  id: root

  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNode source: Pipewire.defaultAudioSource

  readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
  // Jacks (ports) of each output that has several, by node name:
  // { active, ports: [{ name, description }] }. PwNode doesn't expose ports,
  // so pactl fills this in.
  property var portInfo: ({})

  // Output picker entries. An output with several jacks (the onboard card's
  // front headphone and rear line-out) gets one entry per jack.
  readonly property var outputs: {
    var out = []
    for (var n of sinks) {
      var info = portInfo[n.name]
      if (info && info.ports.length > 1) {
        for (var p of info.ports)
          out.push({ label: portLabel(n, p), value: n.id + "|" + p.name, node: n, port: p.name })
      } else {
        out.push({ label: label(n), value: String(n.id), node: n, port: "" })
      }
    }
    return out
  }

  readonly property string currentOutput: {
    if (!sink) return ""
    var info = portInfo[sink.name]
    return info && info.ports.length > 1 ? sink.id + "|" + info.active : String(sink.id)
  }

  readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)

  // Playback streams grouped by app (an app can hold several, Spotify keeps
  // an idle one around): [{ name, nodes }].
  readonly property var apps: {
    var groups = []
    for (var n of Pipewire.nodes.values) {
      if (!n.audio || !n.isStream || n.properties["media.class"] !== "Stream/Output/Audio") continue
      var name = n.properties["application.name"] || n.description || n.name
      // Apps built on Chromium (Spotify) call their stream "Chromium"; the
      // program behind it knows better.
      var binary = n.properties["application.process.binary"] || ""
      if (/^chrom/i.test(name) && binary !== "" && !/chrom/i.test(binary))
        name = binary.charAt(0).toUpperCase() + binary.slice(1)
      // Match what its MPRIS bridge calls it in the player switcher.
      if (name === "Music Player Daemon") name = "MPD"
      var group = groups.find(g => g.name === name)
      if (group) group.nodes.push(n)
      else groups.push({ name: name, nodes: [n] })
    }
    return groups.sort((a, b) => a.name.localeCompare(b.name))
  }

  // A node's volume and mute are only live while something tracks it.
  PwObjectTracker {
    objects: [root.sink, root.source].concat(Pipewire.nodes.values.filter(n => n.isStream))
  }

  // An app's level is its loudest stream's; setting it sets them all.
  function appVolume(app) {
    return Math.max(0, ...app.nodes.map(n => volume(n)))
  }

  function appMuted(app) {
    return app.nodes.every(n => muted(n))
  }

  function setAppVolume(app, value) {
    for (var n of app.nodes) setVolume(n, value)
  }

  function toggleAppMute(app) {
    var mute = !appMuted(app)
    for (var n of app.nodes) if (n.audio) n.audio.muted = mute
  }

  function label(node) {
    return node ? (node.description || node.nickname || node.name) : ""
  }

  function volume(node) {
    return node && node.audio ? node.audio.volume : 0
  }

  function muted(node) {
    return node && node.audio ? node.audio.muted : false
  }

  function setVolume(node, value) {
    if (!node || !node.audio) return
    node.audio.volume = Math.max(0, Math.min(1, value))
  }

  function toggleMute(node) {
    if (node && node.audio) node.audio.muted = !node.audio.muted
  }

  function setDefaultSink(node) {
    Pipewire.preferredDefaultAudioSink = node
  }

  function portLabel(node, port) {
    if (port.name === "analog-output-headphones") return "Front jack"
    if (port.name === "analog-output-lineout") return "Rear jack"
    return label(node) + " · " + port.description
  }

  function pickOutput(value) {
    var entry = outputs.find(o => o.value === value)
    if (!entry) return
    setDefaultSink(entry.node)
    if (!entry.port) return
    // Show the pick straight away; the pactl event confirms it.
    var info = Object.assign({}, portInfo)
    info[entry.node.name] = Object.assign({}, info[entry.node.name], { active: entry.port })
    portInfo = info
    portSetter.command = ["pactl", "set-sink-port", entry.node.name, entry.port]
    portSetter.running = true
  }

  function readPorts(text) {
    var list
    try { list = JSON.parse(text) } catch (e) { return }
    var info = {}
    for (var s of list)
      info[s.name] = { active: s.active_port || "", ports: (s.ports || []).map(p => ({ name: p.name, description: p.description })) }
    portInfo = info
  }

  Process { id: portSetter }

  Process {
    id: portList
    command: ["pactl", "-f", "json", "list", "sinks"]
    stdout: StdioCollector { onStreamFinished: root.readPorts(text) }
  }

  Timer {
    id: portRefresh
    interval: 150
    onTriggered: portList.running = true
  }

  // Re-read the ports whenever a sink or card changes (jack plugged, port
  // switched elsewhere, device added).
  Process {
    id: portWatch
    running: true
    command: ["pactl", "subscribe"]
    stdout: SplitParser {
      onRead: function(line) { if (/ on (sink|card) /.test(line)) portRefresh.restart() }
    }
    onStarted: portRefresh.restart()
    onExited: portWatchRetry.start()
  }

  Timer {
    id: portWatchRetry
    interval: 3000
    onTriggered: portWatch.running = true
  }

  function setDefaultSource(node) {
    Pipewire.preferredDefaultAudioSource = node
  }
}
