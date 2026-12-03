import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.theme

// Bluetooth: power, the devices already paired, and (while `active`) the ones
// in range that are not.
ColumnLayout {
  id: root

  // Look for new devices. Set while the panel is on screen.
  property bool active: false
  // The name + power row. Off where the host already has its own switch.
  property bool showHeader: true

  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool on: adapter !== null && adapter.enabled
  readonly property var paired: Bluetooth.devices.values.filter(d => d.paired || d.connected)
  // A device with no name of its own reports its address instead; those are
  // other people's beacons and earbuds, not something to pair with.
  readonly property var nearby: Bluetooth.devices.values.filter(d => !d.paired && !d.connected && d.name !== ""
    && !/^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i.test(d.name))

  spacing: Theme.spacing

  // Discovery drains batteries on both ends, so only while someone is looking.
  function syncDiscovery() {
    if (adapter) adapter.discovering = active && on
  }
  onActiveChanged: syncDiscovery()
  onOnChanged: syncDiscovery()
  Component.onDestruction: if (adapter) adapter.discovering = false

  // An rfkill soft block (airplane mode, a stray rfkill command) makes BlueZ
  // refuse to power on, so clear it first.
  function setPower(on) {
    if (!adapter) return
    if (on && adapter.state === BluetoothAdapterState.Blocked) {
      Quickshell.execDetached(["rfkill", "unblock", "bluetooth"])
      unblockRetry.restart()
    } else {
      adapter.enabled = on
    }
  }
  Timer {
    id: unblockRetry
    interval: 600
    onTriggered: if (root.adapter) root.adapter.enabled = true
  }

  component Device: Rectangle {
    id: device
    required property var modelData

    Layout.fillWidth: true
    implicitHeight: Theme.rowHeight
    radius: Theme.controlRadius
    color: hover.hovered ? Theme.hover : "transparent"

    HoverHandler { id: hover }

    MouseArea {
      anchors.fill: parent
      onClicked: {
        if (device.modelData.connected) device.modelData.disconnect()
        else if (device.modelData.paired) device.modelData.connect()
        else {
          // Trusted devices reconnect by themselves when switched on.
          device.modelData.trusted = true
          device.modelData.pair()
        }
      }
    }

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 6
      anchors.rightMargin: 6
      spacing: Theme.spacing

      Label {
        text: device.modelData.connected ? Icons.bluetoothConnected : Icons.bluetooth
        font.pixelSize: Theme.iconSize
        color: device.modelData.connected ? Theme.accent : Theme.dim
        elide: Text.ElideNone
      }
      Label {
        text: device.modelData.name
        color: device.modelData.connected ? Theme.accent : Theme.foreground
        Layout.fillWidth: true
      }
      Label {
        visible: device.modelData.connected && device.modelData.batteryAvailable
        text: Math.round(device.modelData.battery * 100) + "%"
        color: Theme.dim
        font.pixelSize: Theme.fontSmall
        elide: Text.ElideNone
      }
      Label {
        visible: !forget.visible
        text: device.modelData.pairing ? "Pairing…"
          : device.modelData.state === BluetoothDeviceState.Connecting ? "Connecting…"
          : device.modelData.connected ? "Connected"
          : device.modelData.paired ? "" : "Pair"
        color: Theme.dim
        font.pixelSize: Theme.fontSmall
        elide: Text.ElideNone
      }
      Label {
        id: forget
        visible: hover.hovered && device.modelData.paired
        text: "Forget"
        color: forgetMouse.containsMouse ? Theme.brightForeground : Theme.dim
        font.pixelSize: Theme.fontSmall
        elide: Text.ElideNone

        MouseArea {
          id: forgetMouse
          anchors.fill: parent
          anchors.margins: -6
          hoverEnabled: true
          onClicked: device.modelData.forget()
        }
      }
    }
  }

  RowLayout {
    visible: root.showHeader
    Layout.fillWidth: true
    spacing: Theme.spacing

    Label { text: "Bluetooth"; font.bold: true }
    Label {
      text: !root.adapter ? "No adapter" : !root.on ? "Off" : root.adapter.discovering ? "Looking for devices…" : "On"
      color: Theme.dim
      Layout.fillWidth: true
    }
    Toggle {
      visible: root.adapter !== null
      checked: root.on
      onToggled: root.setPower(!root.on)
    }
  }

  Separator { Layout.fillWidth: true; visible: root.on && root.showHeader }

  SectionHeader { visible: root.on && root.paired.length > 0; text: "MY DEVICES" }

  ColumnLayout {
    Layout.fillWidth: true
    spacing: 0
    Repeater {
      model: root.on ? root.paired : []
      Device {}
    }
  }

  SectionHeader { visible: root.on && root.active; text: "NEARBY" }

  Label {
    visible: root.on && root.active && root.nearby.length === 0
    text: root.adapter && root.adapter.discovering ? "Looking for devices…" : "Nothing new in range yet"
    color: Theme.dim
  }

  ColumnLayout {
    Layout.fillWidth: true
    spacing: 0
    Repeater {
      model: root.on && root.active ? root.nearby : []
      Device {}
    }
  }
}
