import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs.services
import qs.theme
import qs.ui

// Quick settings, in three groups: connections (Wi-Fi, Bluetooth), now playing
// (with a switch between players), and sound (output, input, per-app levels).
// Scroll on the button changes the volume, right click mutes.
BarButton {
  id: root

  readonly property alias popup: popup

  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool bluetoothOn: adapter !== null && adapter.enabled
  readonly property var pairedDevices: Bluetooth.devices.values.filter(d => d.paired || d.connected)
  readonly property var connectedDevices: pairedDevices.filter(d => d.connected)
  property bool showDevices: false

  // The two-switch icon is its own one-glyph font (assets/build-glyph.py), so
  // the text renderer pixel-snaps it like the Nerd Font icons beside it. With
  // the Fluent icon set on (bin/icons-set), that font's sliders glyph is used.
  FontLoader {
    id: glyphFont
    source: Qt.resolvedUrl("../assets/control-center.otf")
  }

  text: "\ue000"
  fontFamily: Qt.fontFamilies().indexOf("aayork Fluent Icons") >= 0 ? "aayork Fluent Icons" : glyphFont.name
  fontSize: 13
  active: popup.open

  onClicked: function(button) {
    if (button === Qt.RightButton) Audio.toggleMute(Audio.sink)
    else popup.toggle()
  }
  onScrolled: function(delta) {
    Audio.setVolume(Audio.sink, Audio.volume(Audio.sink) + (delta > 0 ? 0.05 : -0.05))
  }

  component Volume: ColumnLayout {
    id: section
    property string title: ""
    property var node: null
    property var devices: []
    property bool input: false
    // Show a live level under the slider. Listens to the device only while on.
    property bool monitoring: false
    signal devicePicked(var node)
    // Override the picker's entries (outputs list one per jack).
    property var options: devices.map(n => ({ label: Audio.label(n), value: n.id }))
    property var current: node ? node.id : null
    property var pick: null

    readonly property bool muted: Audio.muted(node)
    readonly property real level: Audio.volume(node)

    // Peak on a -60..0 dB scale, so normal speech fills a useful part of the bar.
    readonly property real meter: {
      if (!peakMonitor.enabled || peakMonitor.peak <= 0.001) return 0
      return Math.max(0, Math.min(1, 1 + 20 * Math.log10(peakMonitor.peak) / 60))
    }

    PwNodePeakMonitor {
      id: peakMonitor
      node: section.input ? section.node : null
      enabled: section.monitoring && section.node !== null && !section.muted
    }

    Layout.fillWidth: true
    spacing: 6

    SectionHeader { text: section.title }

    RowLayout {
      id: levelRow
      Layout.fillWidth: true
      spacing: Theme.spacing

      IconButton {
        icon: section.input
          ? (section.muted ? Icons.microphoneOff : Icons.microphone)
          : Icons.volume(section.level, section.muted)
        foreground: section.muted ? Theme.dim : Theme.foreground
        enabled: section.node !== null
        onClicked: Audio.toggleMute(section.node)
      }

      Slider {
        id: levelSlider
        Layout.fillWidth: true
        value: section.level
        opacity: section.muted ? 0.5 : 1
        enabled: section.node !== null
        onMoved: function(value) { Audio.setVolume(section.node, value) }
      }

      Label {
        text: Math.round(section.level * 100) + "%"
        color: section.muted ? Theme.dim : Theme.foreground
        font.pixelSize: Theme.fontSmall
        horizontalAlignment: Text.AlignRight
        Layout.preferredWidth: 34
      }
    }

    // Live input level, on its own line and lined up with the slider.
    Rectangle {
      visible: section.input
      Layout.fillWidth: true
      Layout.leftMargin: levelSlider.x
      Layout.rightMargin: levelRow.width - levelSlider.x - levelSlider.width
      Layout.topMargin: -2
      Layout.bottomMargin: 4
      implicitHeight: 3
      radius: Theme.controlRadius
      color: Theme.track

      Rectangle {
        width: parent.width * section.meter
        height: parent.height
        radius: parent.radius
        color: section.meter > 0.95 ? Theme.red : section.meter > 0.8 ? Theme.yellow : Theme.green
        Behavior on width { NumberAnimation { duration: 70 } }
      }
    }

    Select {
      Layout.fillWidth: true
      visible: section.devices.length > 0
      options: section.options
      current: section.current
      onPicked: function(value) {
        if (section.pick) { section.pick(value); return }
        var node = section.devices.find(n => n.id === value)
        if (node) section.devicePicked(node)
      }
    }
  }

  // Icon, name over status, and a switch.
  component SwitchRow: RowLayout {
    id: row
    property string icon: ""
    property string title: ""
    property string status: ""
    property bool available: true
    property bool checked: false
    property bool expandable: false
    property bool expanded: false
    signal toggled()
    signal expandClicked()

    Layout.fillWidth: true
    spacing: 10

    Label {
      text: row.icon
      font.pixelSize: Theme.iconSize
      horizontalAlignment: Text.AlignHCenter
      Layout.preferredWidth: 22
      elide: Text.ElideNone
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 0
      Label { text: row.title; Layout.fillWidth: true }
      Label { text: row.status; color: Theme.dim; font.pixelSize: Theme.fontSmall; Layout.fillWidth: true }
    }

    Toggle {
      visible: row.available
      checked: row.checked
      onToggled: row.toggled()
    }

    IconButton {
      visible: row.expandable
      icon: row.expanded ? Icons.chevronDown : Icons.chevronRight
      onClicked: row.expandClicked()
    }
  }

  Popup {
    id: popup
    anchorItem: root
    contentWidth: winamp.visible ? winamp.implicitWidth : 340
    contentHeight: column.implicitHeight

    onOpenChanged: {
      if (open) Media.refreshPosition()
      else root.showDevices = false
    }

    Timer {
      interval: 1000
      repeat: true
      running: popup.open && Media.hasProgress && Media.playing
      onTriggered: Media.refreshPosition()
    }

    ColumnLayout {
      id: column
      width: parent.width
      spacing: 12

      SwitchRow {
        icon: Net.icon
        title: "Network"
        status: Net.status
        available: Net.wifiDevice !== null
        checked: Net.wifiEnabled
        onToggled: Net.setWifiEnabled(!Net.wifiEnabled)
      }

      SwitchRow {
        icon: !root.bluetoothOn ? Icons.bluetoothOff
          : root.connectedDevices.length > 0 ? Icons.bluetoothConnected : Icons.bluetooth
        title: "Bluetooth"
        status: !root.adapter ? "Unavailable"
          : !root.bluetoothOn ? "Off"
          : root.connectedDevices.length > 0 ? root.connectedDevices.map(d => d.name).join(", ")
          : "On"
        available: root.adapter !== null
        checked: root.bluetoothOn
        expandable: root.bluetoothOn
        expanded: root.showDevices
        onToggled: btPanel.setPower(!root.bluetoothOn)
        onExpandClicked: root.showDevices = !root.showDevices
      }

      // Paired devices, plus a scan for new ones while this is open.
      BluetoothPanel {
        id: btPanel
        visible: root.showDevices && root.bluetoothOn
        showHeader: false
        active: popup.open && root.showDevices
        Layout.fillWidth: true
        Layout.leftMargin: 32
      }

      Separator { Layout.fillWidth: true }

      SectionHeader { text: "NOW PLAYING" }

      // One button per player with a track loaded, when there is more than
      // one; the shown one is highlighted, paused ones have a dim icon.
      Flow {
        visible: Media.loaded.length > 1
        Layout.fillWidth: true
        Layout.topMargin: -4
        spacing: 4

        Repeater {
          model: Media.loaded

          TextButton {
            required property var modelData
            text: Media.name(modelData)
            icon: Media.icon(modelData)
            dimIcon: !modelData.isPlaying
            selected: modelData === Media.player
            onClicked: Media.select(modelData)
          }
        }

        TextButton {
          visible: Media.playingPlayers.length > 1
          text: "Pause others"
          onClicked: Media.pauseOthers()
        }
      }

      WinampPlayer {
        id: winamp
        visible: Config.media.winamp && ready
        active: popup.open && Config.media.winamp
        onCloseRequested: popup.close()
      }

      // The plain card: with the Winamp player off, or no skin to draw.
      RowLayout {
        visible: !winamp.visible
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
          Layout.preferredWidth: 52
          Layout.preferredHeight: 52
          radius: Theme.controlRadius
          color: Theme.alpha(Theme.foreground, 0.04)
          border.width: 1
          border.color: Theme.alpha(Theme.foreground, 0.2)

          Image {
            id: art
            anchors.fill: parent
            anchors.margins: 2
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            source: Media.artUrl
            visible: status === Image.Ready
          }

          Label {
            anchors.centerIn: parent
            visible: !art.visible
            text: Media.icon(Media.player)
            color: Media.hasMedia ? Theme.foreground : Theme.dim
            font.pixelSize: Theme.iconLarge
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 0
          Label {
            text: Media.hasMedia ? Media.title : "Nothing playing"
            color: Media.hasMedia ? Theme.foreground : Theme.dim
            font.bold: Media.hasMedia
            Layout.fillWidth: true
          }
          Label {
            visible: text !== ""
            text: Media.hasMedia ? Media.artist : ""
            color: Theme.dim
            font.pixelSize: Theme.fontSmall
            Layout.fillWidth: true
          }
        }

        IconButton {
          icon: Icons.previous
          enabled: Media.player !== null && Media.player.canGoPrevious
          onClicked: Media.previous()
        }
        IconButton {
          icon: Media.playing ? Icons.pause : Icons.play
          size: Theme.iconLarge
          enabled: Media.player !== null && Media.player.canTogglePlaying
          onClicked: Media.toggle()
        }
        IconButton {
          icon: Icons.next
          enabled: Media.player !== null && Media.player.canGoNext
          onClicked: Media.next()
        }
      }

      Rectangle {
        visible: Media.hasProgress && !winamp.visible
        Layout.fillWidth: true
        implicitHeight: 3
        color: Theme.track

        Rectangle {
          height: parent.height
          width: parent.width * Media.progress
          color: Theme.accent
          Behavior on width { NumberAnimation { duration: 250 } }
        }
      }

      Separator { Layout.fillWidth: true }

      Volume {
        title: "OUTPUT"
        node: Audio.sink
        devices: Audio.sinks
        options: Audio.outputs
        current: Audio.currentOutput
        pick: Audio.pickOutput
      }

      Volume {
        title: "INPUT"
        input: true
        monitoring: popup.open
        node: Audio.source
        devices: Audio.sources
        onDevicePicked: function(node) { Audio.setDefaultSource(node) }
      }

      // Per-app levels, relative to the output volume.
      ColumnLayout {
        visible: Audio.apps.length > 0
        Layout.fillWidth: true
        spacing: 2

        SectionHeader { text: "APPS" }

        Repeater {
          model: Audio.apps

          RowLayout {
            id: app
            required property var modelData
            readonly property bool muted: Audio.appMuted(modelData)
            readonly property real level: Audio.appVolume(modelData)

            Layout.fillWidth: true
            spacing: Theme.spacing

            IconButton {
              icon: Icons.volume(app.level, app.muted)
              foreground: app.muted ? Theme.dim : Theme.foreground
              onClicked: Audio.toggleAppMute(app.modelData)
            }

            Label {
              text: app.modelData.name
              color: app.muted ? Theme.dim : Theme.foreground
              font.pixelSize: Theme.fontSmall
              Layout.preferredWidth: 90
            }

            Slider {
              Layout.fillWidth: true
              value: app.level
              opacity: app.muted ? 0.5 : 1
              onMoved: function(value) { Audio.setAppVolume(app.modelData, value) }
            }

            Label {
              text: Math.round(app.level * 100) + "%"
              color: app.muted ? Theme.dim : Theme.foreground
              font.pixelSize: Theme.fontSmall
              horizontalAlignment: Text.AlignRight
              Layout.preferredWidth: 34
            }
          }
        }
      }
    }
  }
}
