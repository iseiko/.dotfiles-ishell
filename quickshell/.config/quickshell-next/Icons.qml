pragma Singleton

import Quickshell

// Icon names for Glyph. Helpers still pick the variant that matches the current level.
Singleton {
  readonly property string apps:      "apps"
  readonly property string power:     "power"
  readonly property string logout:    "logout"
  readonly property string lock:      "lock"
  readonly property string lockOpen:  "lock-open"
  readonly property string suspend:   "suspend"
  readonly property string hibernate: "hibernate"
  readonly property string reboot:    "reboot"
  readonly property string play:      "play"
  readonly property string pause:     "pause"
  readonly property string prev:      "prev"
  readonly property string next:      "next"
  readonly property string music:     "music"
  readonly property string shuffle:   "shuffle"
  readonly property string repeat:    "repeat"
  readonly property string repeatOne: "repeat-one"
  readonly property string faceid:    "faceid"
  readonly property string checkmark: "checkmark"

  readonly property string bluetooth:          "bluetooth"
  readonly property string bluetoothConnected: "bluetooth-connected"
  readonly property string bluetoothOff:       "bluetooth-off"
  readonly property string wifiOff:            "wifi-off"
  readonly property string wifiNone:           "wifi-none"
  readonly property string ethernet:           "ethernet"

  readonly property string kbdLight:    "kbd-light"
  readonly property string kbdLightOff: "kbd-light-off"

  readonly property string chevronRight: "chevron-right"
  readonly property string chevronLeft:  "chevron-left"
  readonly property string arrowLeft:    "arrow-left"

  function named(name) {
    const known = {
      apps: 1, clipboard: 1, calendar: 1, wallpaper: 1, keyboard: 1, settings: 1,
      install: 1, update: 1, power: 1, lock: 1, "lock-open": 1,
      suspend: 1, hibernate: 1, reboot: 1,
      wifi: 1, bluetooth: 1, music: 1, logout: 1,
      volume: 1, brightness: 1, moon: 1, bell: 1,
      faceid: 1, checkmark: 1, memory: 1, storage: 1, cpu: 1, gpu: 1
    }
    return known[name] ? name : "apps"
  }

  function volume(level, muted) {
    if (muted || level <= 0) return "volume-mute"
    if (level < 0.34)        return "volume-low"
    if (level < 0.67)        return "volume-mid"
    return "volume"
  }

  function wifi(strength) {
    if (strength < 0.3) return "wifi-1"
    if (strength < 0.55) return "wifi-2"
    if (strength < 0.8) return "wifi-3"
    return "wifi"
  }

  function brightness(level) {
    if (level < 0.34) return "brightness-low"
    if (level < 0.67) return "brightness-mid"
    return "brightness"
  }

  function battery(percent, charging) {
    const p = Math.max(0, Math.min(100, Math.round(percent)))
    return "battery:" + p + (charging ? ":charge" : "")
  }
}
