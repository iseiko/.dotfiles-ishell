import qs
import qs.components
pragma Singleton

import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// The media player the bar chip and the music popup are showing
Singleton {
  id: root

  // The player that is playing right now, otherwise the first one available
  readonly property var player: {
    const list = Mpris.players.values
    for (const p of list) if (p.isPlaying) return p
    return list.length > 0 ? list[0] : null
  }

  readonly property bool playing: player ? player.isPlaying : false
  readonly property string title:  player && player.trackTitle ? player.trackTitle : "Unknown title"
  readonly property string artist: player && player.trackArtist ? player.trackArtist : ""
  readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""

  // While the album art and the title fly between the bar and the popup (MusicFlight.qml): 0 = they
  // are in the bar, anything more = they are out, and the bar hides its own
  property real flight: 0

  // Close the music popup when the last player goes away
  onPlayerChanged: if (!player) Visibilities.close("music")
}
