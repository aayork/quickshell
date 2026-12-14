import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.services
import qs.theme

// Winamp's main window, drawn from a classic skin (bin/winamp-skin) and driving
// whichever player the shell is showing (see Media). Every measurement below
// is in the skin's own pixels, the positions being Winamp's fixed layout.
Item {
  id: root

  // Runs the timers and the spectrum only while it is on screen.
  property bool active: false
  // What shows where the skin cuts its corners away.
  property color behind: Theme.background
  // The title bar's close button.
  signal closeRequested()

  property var skin: null
  readonly property bool ready: skin !== null
  readonly property var player: Media.player
  readonly property bool playing: Media.playing
  readonly property bool paused: player !== null && player.playbackState === MprisPlaybackState.Paused

  // Two screen pixels to each skin pixel, as in Audacious's double size.
  readonly property real pixelScale: Hyprland.focusedMonitor?.scale ?? 1
  readonly property real zoom: Math.max(1, Math.round(1.25 * pixelScale)) / pixelScale

  implicitWidth: Math.ceil(275 * zoom)
  implicitHeight: Math.ceil(116 * zoom)

  onActiveChanged: if (active) {
    loadSkin.running = true
    place()
  }

  Process {
    id: loadSkin
    running: true
    command: [Quickshell.shellDir + "/bin/winamp-skin", "show", Config.media.skin]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var next = JSON.parse(text)
          if (JSON.stringify(next) !== JSON.stringify(root.skin)) root.skin = next
        } catch (e) {}
      }
    }
  }

  Connections {
    target: Config.media
    function onSkinChanged() { loadSkin.running = false; loadSkin.running = true }
  }

  // Sits on whole screen pixels, or the skin's own pixels would smear.
  property point nudge: Qt.point(0, 0)
  function place() {
    var at = root.mapToItem(null, 0, 0)
    nudge = Qt.point(Math.round(at.x * pixelScale) / pixelScale - at.x, Math.round(at.y * pixelScale) / pixelScale - at.y)
  }
  onXChanged: place()
  onYChanged: place()
  Component.onCompleted: place()

  // Bitrate and sample rate, from players that tell (Strawberry sends the first).
  function figure(key) {
    var value = player && player.metadata ? Number(player.metadata[key]) : 0
    return value > 0 ? String(Math.round(value)) : ""
  }
  readonly property string kbps: figure("bitrate")
  readonly property string khz: figure("samplerate") === "" ? "" : String(Math.floor(figure("samplerate") / 1000))

  property var bars: []
  Process {
    running: root.active && root.ready && root.playing
    command: [Quickshell.shellDir + "/bin/spectrum"]
    onRunningChanged: if (!running) root.bars = []
    stdout: SplitParser { onRead: line => root.bars = line.split(" ").map(Number) }
  }

  // Bring up the app that is playing, or Strawberry when there is none.
  function openPlayer() {
    if (!player) Quickshell.execDetached(["gtk-launch", "org.strawberrymusicplayer.strawberry"])
    else {
      if (player.canRaise) player.raise()
      var app = (player.desktopEntry || "").replace(/[^\w.-]/g, "")
      if (app !== "") Hyprland.dispatch("hl.dsp.focus({ window = \"class:^(?i)" + app + "$\" })")
    }
    root.closeRequested()
  }

  // One picture cut out of a sheet. Cuts past the sheet's edge are trimmed.
  component Sprite: Image {
    property string sheet: ""
    property int sx: 0
    property int sy: 0
    property int sw: 0
    property int sh: 0
    readonly property var file: root.skin ? root.skin.files[sheet] : undefined
    readonly property int cutW: file ? Math.max(0, Math.min(sw, file.w - sx)) : 0
    readonly property int cutH: file ? Math.max(0, Math.min(sh, file.h - sy)) : 0

    visible: cutW > 0 && cutH > 0
    width: cutW
    height: cutH
    source: cutW > 0 && cutH > 0 ? "file://" + file.path.split("/").map(encodeURIComponent).join("/") : ""
    sourceClipRect: Qt.rect(sx, sy, Math.max(1, cutW), Math.max(1, cutH))
    smooth: false
  }

  // A button whose held-down picture is elsewhere in the same sheet.
  component Push: Sprite {
    id: push
    property int upX: 0
    property int upY: 0
    property int downX: upX
    property int downY: upY
    signal pushed()
    sx: area.pressed ? downX : upX
    sy: area.pressed ? downY : upY
    MouseArea {
      id: area
      anchors.fill: parent
      onClicked: push.pushed()
    }
  }

  // The skin's 5x6 lettering.
  component SkinText: Row {
    id: letters
    property string text: ""
    readonly property var lines: ["abcdefghijklmnopqrstuvwxyz\"@", "0123456789….:()-'!_+\\/[]^&%,=$#", "åöä?*"]
    function cell(c) {
      for (var row = 0; row < lines.length; row++) {
        var column = lines[row].indexOf(c)
        if (column >= 0) return [column, row]
      }
      return c === " " ? [30, 0] : [3, 2]
    }
    // Letters the sheet lacks: drop the accent, then straighten quotes.
    function plain(s) {
      var out = ""
      for (var c of s.toLowerCase().replace(/[‘’`]/g, "'").replace(/[“”]/g, "\"").replace(/[–—]/g, "-")
          .replace(/[{<]/g, "(").replace(/[}>]/g, ")"))
        out += "åöä".includes(c) ? c : c.normalize("NFD").replace(/[̀-ͯ]/g, "")
      return out
    }
    Repeater {
      model: letters.plain(letters.text).split("")
      Item {
        required property string modelData
        readonly property var at: letters.cell(modelData)
        width: 5
        height: 6
        Sprite { sheet: "text"; sx: parent.at[0] * 5; sy: parent.at[1] * 6; sw: 5; sh: 6 }
      }
    }
  }

  component Digit: Sprite {
    property int value: 0
    y: 26
    sheet: root.skin && root.skin.files.nums_ex ? "nums_ex" : "numbers"
    sx: value * 9
    sw: 9
    sh: 13
  }

  Item {
    id: window
    visible: root.ready
    width: 275
    height: 116
    x: root.nudge.x
    y: root.nudge.y
    scale: root.zoom
    transformOrigin: Item.TopLeft
    clip: true

    // Time left instead of time gone; click the time to swap.
    readonly property bool remaining: Config.media.winampRemaining
    readonly property bool stopped: !root.playing && !root.paused
    // A drag on the seek bar shows where it would land until let go.
    readonly property real progress: seek.pressed ? seek.value : Media.progress
    readonly property int seconds: {
      var at = seek.pressed ? seek.value * Media.length : Media.position
      return Math.max(0, Math.floor(remaining && Media.hasProgress ? Media.length - at : at))
    }
    // Two digits of minutes is all there is room for.
    readonly property int minutes: Math.min(99, Math.floor(seconds / 60))

    Sprite { sheet: "main"; sw: 275; sh: 116 }

    // Title bar: click it for the app itself.
    Sprite {
      sheet: "titlebar"; sx: 27; sy: 0; sw: 275; sh: 14
      MouseArea { anchors.fill: parent; onClicked: root.openPlayer() }
    }
    Push { x: 6; y: 3; sheet: "titlebar"; sw: 9; sh: 9; upX: 0; upY: 0; downY: 9; onPushed: root.openPlayer() }
    Push { x: 244; y: 3; sheet: "titlebar"; sw: 9; sh: 9; upX: 9; upY: 0; downY: 9; onPushed: root.closeRequested() }
    Push { x: 254; y: 3; sheet: "titlebar"; sw: 9; sh: 9; upX: 0; upY: 18; downX: 9; onPushed: root.openPlayer() }
    Push { x: 264; y: 3; sheet: "titlebar"; sw: 9; sh: 9; upX: 18; upY: 0; downY: 9; onPushed: root.closeRequested() }

    Sprite { x: 26; y: 28; sheet: "playpaus"; sx: root.playing ? 0 : root.paused ? 9 : 18; sw: 9; sh: 9 }

    Item {
      anchors.fill: parent
      visible: !window.stopped
      // Minus sign: its own cell in the wider sheet, part of the 2 otherwise.
      Digit { x: 36; value: 11; visible: window.remaining && Media.hasProgress && cutW === 9 }
      Sprite {
        x: 38; y: 32
        readonly property var numbers: root.skin ? root.skin.files.nums_ex || root.skin.files.numbers : undefined
        sheet: "numbers"; sx: 20; sy: 6; sw: 5; sh: 1
        visible: window.remaining && Media.hasProgress && numbers !== undefined && numbers.w < 108
      }
      Digit { x: 48; value: Math.floor(window.minutes / 10) }
      Digit { x: 60; value: window.minutes % 10 }
      Digit { x: 78; value: Math.floor(window.seconds % 60 / 10) }
      Digit { x: 90; value: window.seconds % 10 }
    }
    MouseArea { x: 36; y: 26; width: 63; height: 13; onClicked: Config.media.winampRemaining = !Config.media.winampRemaining }

    // Spectrum: 19 bars of 16 steps, each step its own colour.
    Rectangle {
      x: 24; y: 43; width: 76; height: 16
      color: root.skin ? root.skin.viscolor[0] : "black"
      visible: root.bars.length >= 38
      Repeater {
        model: 19
        Item {
          id: bar
          required property int index
          readonly property int level: root.bars[index] ?? 0
          readonly property int peak: root.bars[index + 19] ?? 0
          x: index * 4
          width: 3
          height: 16
          Repeater {
            model: 16
            Rectangle {
              required property int index
              y: index
              width: 3
              height: 1
              visible: index >= 16 - bar.level
              color: root.skin ? root.skin.viscolor[index + 2] : "white"
            }
          }
          Rectangle {
            y: 16 - bar.peak
            width: 3
            height: 1
            visible: bar.peak > 0
            color: root.skin ? root.skin.viscolor[23] : "white"
          }
        }
      }
    }

    // The song, sliding past when it does not fit.
    Item {
      id: marquee
      x: 111; y: 27; width: 154; height: 6
      clip: true
      readonly property string song: {
        if (!Media.hasMedia) return "Nothing playing"
        var length = Math.floor(Media.length)
        return (Media.artist ? Media.artist + " - " : "") + Media.title
          + (length > 0 ? " (" + Math.floor(length / 60) + ":" + String(length % 60).padStart(2, "0") + ")" : "")
      }
      readonly property bool slides: song.length * 5 > width
      readonly property int loop: (song.length + 7) * 5
      property int offset: 0
      onSongChanged: offset = 0
      SkinText {
        x: -marquee.offset
        text: marquee.slides ? marquee.song + "  ***  " + marquee.song : marquee.song
      }
      Timer {
        interval: 50
        repeat: true
        running: root.active && marquee.slides
        onTriggered: marquee.offset = (marquee.offset + 1) % marquee.loop
      }
    }

    // Three figures fit: from 1000 up Winamp counts in hundreds, "49H".
    SkinText { x: 111; y: 43; text: (root.kbps.length > 3 ? Math.floor(root.kbps / 100) + "H" : root.kbps).padStart(3, " "); visible: root.kbps !== "" && !window.stopped }
    SkinText { x: 166 - root.khz.length * 5; y: 43; text: root.khz; visible: root.khz !== "" && !window.stopped }
    Sprite { x: 212; y: 41; sheet: "monoster"; sx: 29; sy: 12; sw: 27; sh: 12 }
    Sprite { x: 239; y: 41; sheet: "monoster"; sx: 0; sy: window.stopped ? 12 : 0; sw: 29; sh: 12 }

    // Volume: the player's own, or the output's for players without one.
    Item {
      id: volume
      x: 107; y: 57; width: 68; height: 13
      readonly property bool own: root.player !== null && root.player.volumeSupported && root.player.canControl
      readonly property real value: Math.max(0, Math.min(1, own ? root.player.volume : Audio.volume(Audio.sink)))
      function set(v) {
        v = Math.max(0, Math.min(1, v))
        if (own) root.player.volume = v
        else Audio.setVolume(Audio.sink, v)
      }
      Sprite { sheet: "volume"; sy: Math.round(volume.value * 27) * 15; sw: 68; sh: 13 }
      Sprite { x: Math.round(volume.value * 51); y: 1; sheet: "volume"; sx: volumeArea.pressed ? 0 : 15; sy: 422; sw: 14; sh: 11 }
      MouseArea {
        id: volumeArea
        anchors.fill: parent
        function follow(mouse) { volume.set((mouse.x - 7) / 51) }
        onPressed: mouse => follow(mouse)
        onPositionChanged: mouse => follow(mouse)
        onWheel: wheel => volume.set(volume.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))
      }
    }

    // Balance stays centred: players do not offer it.
    Item {
      x: 177; y: 57; width: 38; height: 13
      readonly property string sheet: root.skin && root.skin.files.balance ? "balance" : "volume"
      Sprite { sheet: parent.sheet; sx: 9; sw: 38; sh: 13 }
      Sprite { x: 12; y: 1; sheet: parent.sheet; sx: 15; sy: 422; sw: 14; sh: 11 }
    }

    Push { x: 219; y: 58; sheet: "shufrep"; sw: 23; sh: 12; upX: 0; upY: 61; downX: 46; onPushed: root.openPlayer() }
    Push { x: 242; y: 58; sheet: "shufrep"; sw: 23; sh: 12; upX: 23; upY: 61; downX: 69; onPushed: root.openPlayer() }

    Item {
      x: 16; y: 72; width: 248; height: 10
      Sprite { sheet: "posbar"; sw: 248; sh: 10 }
      Sprite {
        x: Math.round(window.progress * 219)
        visible: Media.hasProgress && !window.stopped && cutW > 0
        sheet: "posbar"; sx: seek.pressed ? 278 : 248; sw: 29; sh: 10
      }
      MouseArea {
        id: seek
        anchors.fill: parent
        enabled: Media.hasProgress && root.player !== null && root.player.canSeek
        property real value: 0
        function follow(mouse) { value = Math.max(0, Math.min(1, (mouse.x - 14) / 219)) }
        onPressed: mouse => follow(mouse)
        onPositionChanged: mouse => follow(mouse)
        onReleased: Media.seek(value * Media.length)
      }
    }

    Push { x: 16; y: 88; sheet: "cbuttons"; sw: 23; sh: 18; upX: 0; downY: 18; onPushed: Media.previous() }
    Push { x: 39; y: 88; sheet: "cbuttons"; sw: 23; sh: 18; upX: 23; downY: 18; onPushed: if (root.player && root.player.canPlay) root.player.play() }
    Push { x: 62; y: 88; sheet: "cbuttons"; sw: 23; sh: 18; upX: 46; downY: 18; onPushed: if (!window.stopped) Media.toggle() }
    Push { x: 85; y: 88; sheet: "cbuttons"; sw: 23; sh: 18; upX: 69; downY: 18; onPushed: if (root.player && root.player.canControl) root.player.stop() }
    Push { x: 108; y: 88; sheet: "cbuttons"; sw: 22; sh: 18; upX: 92; downY: 18; onPushed: Media.next() }
    Push { x: 136; y: 89; sheet: "cbuttons"; sw: 22; sh: 16; upX: 114; downY: 16; onPushed: root.openPlayer() }

    Push {
      readonly property bool on: root.player !== null && root.player.shuffleSupported && root.player.shuffle
      x: 164; y: 89; sheet: "shufrep"; sw: 47; sh: 15; upX: 28; upY: on ? 30 : 0; downY: upY + 15
      onPushed: if (root.player && root.player.shuffleSupported && root.player.canControl) root.player.shuffle = !on
    }
    Push {
      readonly property bool on: root.player !== null && root.player.loopSupported && root.player.loopState !== MprisLoopState.None
      x: 210; y: 89; sheet: "shufrep"; sw: 28; sh: 15; upX: 0; upY: on ? 30 : 0; downY: upY + 15
      onPushed: if (root.player && root.player.loopSupported && root.player.canControl)
        root.player.loopState = on ? MprisLoopState.None : MprisLoopState.Playlist
    }

    // The corners the skin cuts away, painted as what is behind it.
    Repeater {
      model: root.skin ? root.skin.outside : []
      Rectangle {
        required property var modelData
        x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]
        color: root.behind
      }
    }
  }
}
