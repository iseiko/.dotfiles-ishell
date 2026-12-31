import qs
import qs.services
import qs.components
import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.UPower

// A settings center for the current Arch Linux + Hyprland setup.
Item {
  id: root

  implicitWidth: 1040
  implicitHeight: 680
  readonly property real inset: 12
  readonly property real cardRadius: Motion.panelInner(inset)
  // A privileged command may still be waiting for authorization: keep the page alive until it ends
  readonly property bool busy: setChargeLimitProc.running || powerButtonProc.running || removeProc.running
                               || applyMonitorProc.running || profilePictureSaveProc.running

  property string activeTab: "Home"
  property string audioOpenList: ""
  property string searchText: ""
  property string distroName: "Arch Linux"
  property string distroId: "arch"
  property string cpuName: "Detecting processor..."
  property string gpuName: "Detecting graphics..."
  property string ramText: "Reading memory..."
  property string storageText: "Reading storage..."
  property real ramUsed: 0
  property real ramTotal: 0
  property real storageUsed: 0
  property real storageTotal: 0
  property real cpuUsage: 0
  property real gpuUsage: -1
  property real diskReadRate: 0
  property real diskWriteRate: 0
  property real networkDownRate: 0
  property real networkUpRate: 0
  property var cpuHistory: []
  property var gpuHistory: []
  property var diskHistory: []
  property var networkHistory: []
  property var previousCpu: []
  property var previousDisk: null
  property var previousNetwork: null
  property double previousDiskSampleTime: 0
  property double previousNetworkSampleTime: 0
  property var monitors: []
  property string selectedMonitorName: ""
  property string draftMode: ""
  property string draftResolution: ""
  property string draftRefreshRate: ""
  property string displayOpenDropdown: ""
  property real draftScale: 1
  property bool draftHdr: false
  property string displayError: ""
  property string displayNotice: ""
  property var pacmanApps: []
  property var flatpakApps: []
  property var appImages: []
  property var pendingApp: null
  property string appError: ""
  property string appNotice: ""
  property bool flatpakAvailable: true
  property string chargeStartPath: ""
  property string chargeEndPath: ""
  property int chargeStart: 0
  property int chargeEnd: 0
  property int draftChargeStart: 60
  property int draftChargeEnd: 80
  property string profilePicture: "file://" + Quickshell.env("HOME") + "/.face"
  property bool profilePickerOpen: false
  Spring { id: pickerSpring; to: root.profilePickerOpen ? 1 : 0 }
  readonly property real profilePickerProgress: Motion.clamp01(pickerSpring.value)
  property string profilePickerError: ""
  property string profilePictureError: ""
  property string powerButtonAction: ""
  property string powerError: ""
  property string powerNotice: ""

  readonly property var battery: UPower.displayDevice
  readonly property string username: Quickshell.env("USER") || "User"
  readonly property string desktopName: Quickshell.env("XDG_CURRENT_DESKTOP") || "Hyprland"
  onActiveTabChanged: {
    if (activeTab === "Wi-Fi") {
      Wifi.refresh()
      Wifi.refreshSaved()
      Wifi.rescan()
    }
    if (Bluetooth.defaultAdapter)
      Bluetooth.defaultAdapter.discovering = activeTab === "Bluetooth" && Bluetooth.defaultAdapter.enabled
    if (activeTab === "Power") {
      Power.refresh()
      refreshChargeLimit()
      refreshPowerButtonAction()
    }
    if (activeTab === "Audio")
      Audio.refreshCards()
    if (activeTab === "Display") refreshMonitors()
    if (activeTab === "Apps") refreshApps()
    if (activeTab === "Activity") sample()
  }

  function sample() {
    for (const proc of [cpuProc, gpuProc, diskProc, networkProc, memoryProc, storageProc])
      if (!proc.running) proc.running = true
  }

  readonly property var selectedMonitor: {
    for (const monitor of monitors) {
      if (monitor.name === selectedMonitorName) return monitor
    }

    return monitors.length > 0 ? monitors[0] : null
  }
  readonly property var modeOptions: selectedMonitor && Array.isArray(selectedMonitor.availableModes)
    ? selectedMonitor.availableModes : []
  readonly property var resolutionOptions: {
    const options = []
    for (const mode of modeOptions) {
      const resolution = String(mode).split("@")[0]
      if (resolution && options.indexOf(resolution) < 0) options.push(resolution)
    }
    return options
  }
  readonly property var refreshRateOptions: {
    const options = []
    for (const mode of modeOptions) {
      const parts = String(mode).split("@")
      if (parts.length < 2 || parts[0] !== draftResolution || options.indexOf(parts[1]) >= 0) continue
      options.push(parts[1])
    }
    return options
  }
  readonly property var appEntries: {
    const q = searchText.toLowerCase()
    return pacmanApps.concat(flatpakApps, appImages)
      .filter(app => app.name.toLowerCase().includes(q) || app.id.toLowerCase().includes(q))
      .sort((a, b) => a.name.localeCompare(b.name))
  }

  function appendSample(history, value) {
    const next = history.concat([value])
    return next.slice(Math.max(0, next.length - 48))
  }

  function duration(seconds) {
    const minutes = Math.round(seconds / 60)
    if (minutes < 1) return "less than a minute"
    const hours = Math.floor(minutes / 60)
    const remainder = minutes % 60
    if (hours === 0) return remainder + " min"
    return remainder === 0 ? hours + " h" : hours + " h " + remainder + " min"
  }

  function refreshChargeLimit() {
    if (!chargeThresholdProc.running) chargeThresholdProc.running = true
  }

  function saveProfilePicture(path) {
    if (!path.startsWith("/")) return
    profilePictureError = ""
    const match = path.match(/\.([A-Za-z0-9]{1,8})$/)
    const extension = match ? match[1].toLowerCase() : "img"
    profilePictureSaveProc.command = [
      "sh", "-c",
      'data="${XDG_DATA_HOME:-$HOME/.local/share}/quickshell"; state="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell"; mkdir -p "$data" "$state" && cp -- "$1" "$data/profile-picture.$2" && printf "%s\\n" "$data/profile-picture.$2" > "$state/profile-picture" && printf "%s\\n" "$data/profile-picture.$2"',
      "quickshell-profile-picture", path, extension
    ]
    profilePictureSaveProc.running = true
  }

  function refreshPowerButtonAction() {
    if (!powerButtonConfigProc.running) powerButtonConfigProc.running = true
  }

  function parsePowerButtonAction(text) {
    const match = text.match(/^HandlePowerKey=(ignore|suspend|hibernate|poweroff)$/m)
    powerButtonAction = match ? match[1] : ""
  }

  function parseChargeLimit(text) {
    for (const line of text.trim().split("\n")) {
      const fields = line.split("\t")
      if (fields.length !== 4) continue
      const [startPath, startText, endPath, endText] = fields
      const start = Number(startText)
      const end = Number(endText)
      if (!startPath.startsWith("/sys/class/power_supply/")
          || !endPath.startsWith("/sys/class/power_supply/")
          || !startPath.endsWith("/charge_control_start_threshold")
          || !endPath.endsWith("/charge_control_end_threshold")
          || !isFinite(start) || !isFinite(end)) continue
      chargeStartPath = startPath
      chargeEndPath = endPath
      chargeStart = start
      chargeEnd = end
      draftChargeStart = start
      draftChargeEnd = end
      return
    }
    chargeStartPath = ""
    chargeEndPath = ""
  }

  function applyChargeThresholds() {
    if (!chargeStartPath || !chargeEndPath
        || !Number.isInteger(draftChargeStart) || !Number.isInteger(draftChargeEnd)
        || draftChargeStart < 0 || draftChargeStart > 100
        || draftChargeEnd < 1 || draftChargeEnd > 100
        || draftChargeStart >= draftChargeEnd) return
    powerError = ""
    powerNotice = ""
    setChargeLimitProc.command = [
      "pkexec", "sh", "-c",
      'case "$1:$2" in *[!0-9:]*|:*|*:) exit 2 ;; esac; [ "$1" -ge 0 ] && [ "$1" -lt "$2" ] && [ "$2" -le 100 ] || exit 2; case "$3" in /sys/class/power_supply/*/charge_control_start_threshold) ;; *) exit 2 ;; esac; case "$4" in /sys/class/power_supply/*/charge_control_end_threshold) ;; *) exit 2 ;; esac; old_end=$(cat "$4") || exit; if [ "$1" -gt "$old_end" ]; then printf "%s\\n" "$2" > "$4" && printf "%s\\n" "$1" > "$3"; else printf "%s\\n" "$1" > "$3" && printf "%s\\n" "$2" > "$4"; fi',
      "quickshell-charge-thresholds", String(draftChargeStart), String(draftChargeEnd),
      chargeStartPath, chargeEndPath
    ]
    setChargeLimitProc.running = true
  }

  function applyPowerButtonAction() {
    if (!["ignore", "suspend", "hibernate", "poweroff"].includes(powerButtonAction)) return
    powerError = ""
    powerNotice = ""
    powerButtonProc.command = [
      "pkexec", "sh", "-c",
      'install -d -m 0755 /etc/systemd/logind.conf.d && printf "[Login]\\nHandlePowerKey=%s\\n" "$1" > /etc/systemd/logind.conf.d/90-quickshell-settings.conf',
      "quickshell-power-button", powerButtonAction
    ]
    powerButtonProc.running = true
  }

  function formatBytes(value) {
    if (!isFinite(value) || value < 0) return "Unavailable"
    const units = ["B", "KB", "MB", "GB", "TB"]
    let amount = value
    let unit = 0
    while (amount >= 1024 && unit < units.length - 1) {
      amount /= 1024
      unit++
    }
    return amount.toFixed(unit === 0 ? 0 : 1) + " " + units[unit]
  }

  function parseOsRelease(text) {
    const values = {}
    for (const line of text.split("\n")) {
      const match = line.match(/^([A-Z_]+)=(.*)$/)
      if (!match) continue
      values[match[1]] = match[2].replace(/^"(.*)"$/, "$1").replace(/^'(.*)'$/, "$1")
    }
    distroName = values.PRETTY_NAME || values.NAME || "Linux"
    distroId = values.ID || "linux"
  }

  function parseMeminfo(text) {
    const total = text.match(/^MemTotal:\s+(\d+)/m)
    const available = text.match(/^MemAvailable:\s+(\d+)/m)
    if (!total || !available) {
      ramText = "Memory information unavailable"
      return
    }
    ramTotal = Number(total[1]) * 1024
    ramUsed = Math.max(0, ramTotal - Number(available[1]) * 1024)
    ramText = formatBytes(ramUsed) + " of " + formatBytes(ramTotal)
  }

  function parseStorage(text) {
    const lines = text.trim().split("\n")
    if (lines.length < 2) {
      storageText = "Storage information unavailable"
      return
    }
    const fields = lines[1].trim().split(/\s+/)
    if (fields.length < 6) {
      storageText = "Storage information unavailable"
      return
    }
    storageTotal = Number(fields[1]) * 1024
    storageUsed = Number(fields[2]) * 1024
    storageText = formatBytes(storageUsed) + " of " + formatBytes(storageTotal) + " used"
  }

  function parseCpu(text) {
    const fields = text.trim().split(/\s+/).slice(1).map(Number)
    if (fields.length < 4) return
    const total = fields.reduce((sum, value) => sum + value, 0)
    const idle = fields[3] + (fields[4] || 0)
    if (previousCpu.length > 0) {
      const deltaTotal = total - previousCpu[0]
      const deltaIdle = idle - previousCpu[1]
      if (deltaTotal > 0) {
        cpuUsage = Math.max(0, Math.min(100, (1 - deltaIdle / deltaTotal) * 100))
        cpuHistory = appendSample(cpuHistory, cpuUsage)
      }
    }
    previousCpu = [total, idle]
  }

  function parseDiskStats(text) {
    let readSectors = 0
    let writtenSectors = 0
    for (const line of text.trim().split("\n")) {
      const fields = line.trim().split(/\s+/)
      const device = fields[2] || ""
      if (!/^(nvme\d+n\d+|sd[a-z]+|vd[a-z]+|xvd[a-z]+|mmcblk\d+)$/.test(device)) continue
      readSectors += Number(fields[5]) || 0
      writtenSectors += Number(fields[9]) || 0
    }
    const now = Date.now()
    if (previousDisk && previousDiskSampleTime > 0) {
      const seconds = Math.max(0.1, (now - previousDiskSampleTime) / 1000)
      diskReadRate = Math.max(0, (readSectors - previousDisk[0]) * 512 / seconds)
      diskWriteRate = Math.max(0, (writtenSectors - previousDisk[1]) * 512 / seconds)
      diskHistory = appendSample(diskHistory, Math.min(100, (diskReadRate + diskWriteRate) / 1048576 * 10))
    }
    previousDisk = [readSectors, writtenSectors]
    previousDiskSampleTime = now
  }

  function parseNetworkStats(text) {
    let received = 0
    let transmitted = 0
    for (const line of text.trim().split("\n").slice(2)) {
      const fields = line.trim().split(/[:\s]+/)
      if (fields.length < 10 || fields[0] === "lo") continue
      received += Number(fields[1]) || 0
      transmitted += Number(fields[9]) || 0
    }
    const now = Date.now()
    if (previousNetwork && previousNetworkSampleTime > 0) {
      const seconds = Math.max(0.1, (now - previousNetworkSampleTime) / 1000)
      networkDownRate = Math.max(0, (received - previousNetwork[0]) / seconds)
      networkUpRate = Math.max(0, (transmitted - previousNetwork[1]) / seconds)
      networkHistory = appendSample(networkHistory,
        Math.min(100, (networkDownRate + networkUpRate) / 1048576 * 10))
    }
    previousNetwork = [received, transmitted]
    previousNetworkSampleTime = now
  }

  function refreshMonitors() {
    if (!monitorProc.running) monitorProc.running = true
  }

  function parseMonitorData(text) {
    try {
      monitors = JSON.parse(text)
      if (monitors.length === 0) {
        selectedMonitorName = ""
        return
      }
      if (!monitors.some(m => m.name === selectedMonitorName))
        selectedMonitorName = monitors[0].name
      selectMonitor(selectedMonitorName)
    } catch (error) {
      displayError = "Could not read monitor information: " + error.message
    }
  }

  function selectMonitor(name) {
    selectedMonitorName = name
    displayOpenDropdown = ""
    const monitor = selectedMonitor
    if (!monitor) return
    draftMode = monitor.width + "x" + monitor.height + "@"
      + Number(monitor.refreshRate).toFixed(2) + "Hz"
    const parts = draftMode.split("@")
    draftResolution = parts[0]
    draftRefreshRate = parts[1]
    draftScale = Number(monitor.scale)
    draftHdr = monitor.cm === "hdr"
    displayError = ""
  }

  function selectResolution(resolution) {
    draftResolution = resolution
    const rates = []
    for (const mode of modeOptions) {
      const parts = String(mode).split("@")
      if (parts.length > 1 && parts[0] === resolution && rates.indexOf(parts[1]) < 0)
        rates.push(parts[1])
    }
    if (rates.indexOf(draftRefreshRate) < 0)
      draftRefreshRate = rates.length > 0 ? rates[0] : ""
    draftMode = draftResolution && draftRefreshRate ? draftResolution + "@" + draftRefreshRate : ""
  }

  function selectRefreshRate(rate) {
    draftRefreshRate = rate
    draftMode = draftResolution && rate ? draftResolution + "@" + rate : ""
  }

  function applyDisplaySettings() {
    if (!selectedMonitor || draftMode === "") return
    displayError = ""
    displayNotice = ""
    applyMonitorProc.command = [
      "hyprctl", "keyword", "monitor",
      selectedMonitor.name + "," + draftMode + ",auto," + draftScale.toFixed(2)
        + (draftHdr ? ",bitdepth,10,cm,hdr" : "")
    ]
    applyMonitorProc.running = true
  }

  function refreshApps() {
    appError = ""
    pacmanProc.running = true
    flatpakProc.running = true
    appImageProc.running = true
  }

  function askRemove(app) {
    pendingApp = app
  }

  function removeApp(app) {
    if (!app) return
    appNotice = ""
    appError = ""
    if (app.kind === "pacman") {
      removeProc.command = ["pkexec", "pacman", "-Rns", "--noconfirm", "--", app.id]
    } else if (app.kind === "flatpak") {
      removeProc.command = ["flatpak", "uninstall", "--noninteractive",
                            app.installation === "system" ? "--system" : "--user", app.id]
    } else if (app.kind === "appimage") {
      removeProc.command = ["gio", "trash", app.path, app.desktopFile]
    } else {
      return
    }
    pendingApp = null
    removeProc.running = true
  }

  function tabIcon(tab) {
    const icons = {
      "Home": Icons.apps, "Display": Icons.named("brightness"), "Audio": Icons.volume(Audio.volume, Audio.muted),
      "Wi-Fi": Icons.wifi(Wifi.strength), "Bluetooth": Icons.bluetooth,
      "Apps": Icons.apps, "Activity": Icons.named("settings"), "Power": Icons.battery(100, false)
    }
    return icons[tab] || Icons.apps
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Process {
    running: true
    command: ["cat", "/etc/os-release"]
    stdout: StdioCollector { onStreamFinished: root.parseOsRelease(text) }
  }
  Process {
    running: true
    command: ["sh", "-c", "lscpu | sed -n 's/^Model name:[[:space:]]*//p' | head -n 1"]
    stdout: StdioCollector {
      onStreamFinished: root.cpuName = text.trim() || "Processor information unavailable"
    }
  }
  Process {
    running: true
    command: ["sh", "-c", "lspci -mm 2>/dev/null | grep -E 'VGA compatible controller|3D controller|Display controller' | head -n 1"]
    stdout: StdioCollector {
      onStreamFinished: {
        const fields = text.trim().split('"')
        root.gpuName = fields.length > 3 ? fields[3] : "Graphics information unavailable"
      }
    }
  }
  Process {
    running: true
    command: ["cat", "/proc/meminfo"]
    stdout: StdioCollector { onStreamFinished: root.parseMeminfo(text) }
  }
  Process {
    running: true
    command: ["df", "-Pk", "/"]
    stdout: StdioCollector { onStreamFinished: root.parseStorage(text) }
  }

  Process {
    id: monitorProc
    command: ["hyprctl", "-j", "monitors"]
    stdout: StdioCollector { onStreamFinished: root.parseMonitorData(text) }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") root.displayError = text.trim()
    }
  }
  Process {
    id: chargeThresholdProc
    command: ["sh", "-c",
      'for end in /sys/class/power_supply/*/charge_control_end_threshold; do start="${end%charge_control_end_threshold}charge_control_start_threshold"; [ -r "$start" ] && [ -r "$end" ] || continue; printf "%s\\t" "$start"; cat "$start"; printf "%s\\t" "$end"; cat "$end"; done']
    stdout: StdioCollector { onStreamFinished: root.parseChargeLimit(text) }
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) root.powerError = "Could not read the battery charge thresholds."
    }
  }
  Process {
    id: profilePictureLoadProc
    command: ["cat", (Quickshell.env("XDG_STATE_HOME")
      || Quickshell.env("HOME") + "/.local/state") + "/quickshell/profile-picture"]
    stdout: StdioCollector {
      onStreamFinished: {
        const path = text.trim()
        if (path.startsWith("/") || path.startsWith("file:///")) root.profilePicture = path
      }
    }
  }
  Process {
    id: profilePictureSaveProc
    stdout: StdioCollector { id: profilePictureSaveOut }
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.profilePictureError = "Could not save the profile picture."
        root.profilePickerError = root.profilePictureError
        return
      }
      root.profilePicture = profilePictureSaveOut.text.trim()
      root.profilePickerOpen = false
    }
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim() === "") return
        root.profilePictureError = text.trim()
        root.profilePickerError = root.profilePictureError
      }
    }
  }
  Process {
    id: powerButtonConfigProc
    command: ["sh", "-c",
      'test -r /etc/systemd/logind.conf.d/90-quickshell-settings.conf && cat /etc/systemd/logind.conf.d/90-quickshell-settings.conf || true']
    stdout: StdioCollector { onStreamFinished: root.parsePowerButtonAction(text) }
  }
  Process {
    id: setChargeLimitProc
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.powerError = "Could not set the charge limit. Check that a Polkit authorization agent is running."
        return
      }
      root.powerNotice = "Charge thresholds set: start at " + root.draftChargeStart
        + "% and stop at " + root.draftChargeEnd + "%."
      root.refreshChargeLimit()
    }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") root.powerError = text.trim()
    }
  }
  Process {
    id: powerButtonProc
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.powerError = "Could not save the power-button action. Check that a Polkit authorization agent is running."
        return
      }
      root.powerNotice = "Power-button action saved. It takes effect after the next reboot."
    }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") root.powerError = text.trim()
    }
  }
  Process {
    id: applyMonitorProc
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.displayError = "Hyprland could not apply these monitor settings."
        return
      }
      root.displayNotice = "Display settings applied for this session."
      monitorRefresh.restart()
    }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") root.displayError = text.trim()
    }
  }
  Timer {
    id: monitorRefresh
    interval: 500
    onTriggered: root.refreshMonitors()
  }

  Process {
    id: pacmanProc
    command: ["pacman", "-Qqe"]
    stdout: StdioCollector {
      onStreamFinished: root.pacmanApps = text.trim().split("\n").filter(Boolean)
        .map(name => ({ kind: "pacman", id: name, name: name, detail: "Pacman package (official repo or AUR)" }))
    }
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) root.appError = "Could not list pacman packages."
    }
  }
  Process {
    id: flatpakProc
    command: ["flatpak", "list", "--app", "--columns=application,name,installation"]
    stdout: StdioCollector {
      onStreamFinished: {
        root.flatpakAvailable = true
        root.flatpakApps = text.trim().split("\n").filter(Boolean).map(line => {
          const fields = line.trim().split(/\s{2,}/)
          return {
            kind: "flatpak",
            id: fields[0] || "",
            name: fields[1] || fields[0] || "",
            installation: /system/i.test(fields[2] || "") ? "system" : "user",
            detail: "Flatpak application"
          }
        }).filter(app => app.id !== "")
      }
    }
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.flatpakAvailable = false
        root.flatpakApps = []
      }
    }
  }
  Process {
    id: appImageProc
    command: ["sh", "-c",
      'find "$HOME/.local/share/applications" -type f -name "*.desktop" -exec sh -c \'for f do name=$(sed -n "s/^Name=//p" "$f" | head -n 1); exec=$(sed -n "s/^Exec=//p" "$f" | head -n 1); image=$(printf "%s\\n" "$exec" | sed -nE "s/^\\\"?([^ \\\"%]+[.]([Aa][Pp][Pp][Ii][Mm][Aa][Gg][Ee]))\\\"?.*/\\1/p"); if [ -n "$image" ] && [ -f "$image" ]; then printf "%s\\t%s\\t%s\\n" "$name" "$image" "$f"; fi; done\' sh {} + 2>/dev/null']
    stdout: StdioCollector {
      onStreamFinished: {
        const entries = []
        for (const line of text.trim().split("\n")) {
          const fields = line.split("\t")
          if (fields.length !== 3) continue
          entries.push({
            kind: "appimage",
            name: fields[0] || fields[1].split("/").pop(),
            id: fields[1],
            path: fields[1],
            desktopFile: fields[2],
            detail: "AppImage"
          })
        }
        root.appImages = entries
      }
    }
  }
  Process {
    id: removeProc
    stdout: StdioCollector { id: removeOut }
    stderr: StdioCollector { id: removeErr }
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        const message = (removeErr.text + " " + removeOut.text).trim()
        root.appError = message || "The application could not be removed. Check that a Polkit authorization agent is running."
      } else {
        root.appNotice = "Application removed."
        root.refreshApps()
      }
    }
  }

  Process {
    id: cpuProc
    command: ["cat", "/proc/stat"]
    stdout: StdioCollector { onStreamFinished: root.parseCpu(text.split("\n")[0]) }
  }
  Process {
    id: gpuProc
    command: ["sh", "-c",
      'for f in /sys/class/drm/card*/device/gpu_busy_percent; do if [ -r "$f" ]; then cat "$f"; exit 0; fi; done; if command -v nvidia-smi >/dev/null 2>&1; then nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits | head -n 1; fi']
    stdout: StdioCollector {
      onStreamFinished: {
        const value = parseFloat(text.trim())
        root.gpuUsage = isFinite(value) ? Math.max(0, Math.min(100, value)) : -1
        if (root.gpuUsage >= 0) root.gpuHistory = root.appendSample(root.gpuHistory, root.gpuUsage)
      }
    }
  }
  Process {
    id: diskProc
    command: ["cat", "/proc/diskstats"]
    stdout: StdioCollector { onStreamFinished: root.parseDiskStats(text) }
  }
  Process {
    id: networkProc
    command: ["cat", "/proc/net/dev"]
    stdout: StdioCollector { onStreamFinished: root.parseNetworkStats(text) }
  }
  Timer {
    interval: 1500
    repeat: true
    running: Visibilities.settings && root.activeTab === "Activity"
    onTriggered: root.sample()
  }
  Process {
    id: memoryProc
    command: ["cat", "/proc/meminfo"]
    stdout: StdioCollector { onStreamFinished: root.parseMeminfo(text) }
  }
  Process {
    id: storageProc
    command: ["df", "-Pk", "/"]
    stdout: StdioCollector { onStreamFinished: root.parseStorage(text) }
  }
  Timer {
    interval: 3000
    repeat: true
    running: Visibilities.settings && root.activeTab === "Power"
    onTriggered: Power.refresh()
  }
  Connections {
    id: opened1
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened1.onSettingsChanged)
    function onSettingsChanged() {
      if (Visibilities.settings) {
        if (root.activeTab === "Audio")
          Audio.refreshCards()
        if (root.activeTab === "Power") {
          Power.refresh()
          root.refreshChargeLimit()
          root.refreshPowerButtonAction()
        }
        if (root.activeTab === "Bluetooth" && Bluetooth.defaultAdapter)
          Bluetooth.defaultAdapter.discovering = Bluetooth.defaultAdapter.enabled
      } else {
        root.profilePickerOpen = false
        if (!Visibilities.bluetooth && Bluetooth.defaultAdapter)
          Bluetooth.defaultAdapter.discovering = false
      }
    }
  }

  component ActionButton: Rectangle {
    id: action
    property string label: ""
    property bool emphasized: false
    property bool disabled: false
    signal clicked()
    implicitWidth: actionText.implicitWidth + 28
    width: implicitWidth
    height: 38
    radius: Motion.controlRadius
    color: disabled ? Theme.surface : emphasized ? Theme.accent
         : actionMouse.containsMouse ? Theme.overlay : Theme.surface
    opacity: disabled ? 0.5 : 1
    Text {
      id: actionText
      anchors.centerIn: parent
      text: action.label
      color: action.emphasized ? Theme.base : Theme.text
      font.pixelSize: 13
      font.bold: action.emphasized
    }
    MouseArea {
      id: actionMouse
      anchors.fill: parent
      hoverEnabled: true
      enabled: !action.disabled
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: action.clicked()
    }
  }

  component InfoCard: Rectangle {
    property string heading: ""
    property string value: ""
    property string detail: ""
    property string icon: ""
    implicitWidth: 220
    implicitHeight: 104
    radius: root.cardRadius
    color: Theme.surface
    Glyph {
      anchors { left: parent.left; top: parent.top; leftMargin: 14; topMargin: 12 }
      name: parent.icon
      color: Theme.accent
      size: 18
    }

    Text {
      anchors { left: parent.left; top: parent.top; leftMargin: 44; topMargin: 14; right: parent.right; rightMargin: 12 }
      text: parent.heading
      color: Theme.muted
      font.pixelSize: 12
      elide: Text.ElideRight
    }
    Text {
      anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 12; topMargin: 42 }
      text: parent.value
      color: Theme.text
      font.pixelSize: 16
      font.bold: true
      elide: Text.ElideRight
    }
    Text {
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 12; bottomMargin: 10 }
      text: parent.detail
      color: Theme.subtext
      font.pixelSize: 12
      elide: Text.ElideRight
    }
  }

  component MetricCard: Rectangle {
    id: metric
    onSamplesChanged: chart.requestPaint()
    property string heading: ""
    property string valueText: ""
    property string detail: ""
    property real level: 0
    property var samples: []
    implicitWidth: 300
    implicitHeight: 190
    radius: root.cardRadius
    color: Theme.surface
    Text {
      anchors { left: parent.left; top: parent.top; leftMargin: 16; topMargin: 14 }
      text: parent.heading
      color: Theme.subtext
      font.pixelSize: 14
      font.bold: true
    }
    Text {
      anchors { right: parent.right; top: parent.top; rightMargin: 16; topMargin: 13 }
      text: parent.valueText
      color: Theme.text
      font.pixelSize: 18
      font.bold: true
    }
    Canvas {
      id: chart
      anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 14; topMargin: 50 }
      height: 92
      onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        const data = metric.samples
        if (data.length < 2) return
        ctx.beginPath()
        ctx.lineWidth = 2.5
        ctx.strokeStyle = Theme.accent
        for (let i = 0; i < data.length; i++) {
          const x = i * width / (data.length - 1)
          const y = height - Math.max(0, Math.min(100, data[i])) / 100 * height
          if (i === 0) ctx.moveTo(x, y)
          else ctx.lineTo(x, y)
        }
        ctx.stroke()
      }
      onWidthChanged: requestPaint()
    }
    Text {
      anchors { left: parent.left; bottom: parent.bottom; leftMargin: 16; bottomMargin: 14 }
      text: parent.detail
      color: Theme.muted
      font.pixelSize: 12
      elide: Text.ElideRight
    }
    Component.onCompleted: chart.requestPaint()
  }

  Row {
    anchors.fill: parent
    anchors.margins: 12

    Rectangle {
      id: sidebar
      width: 210
      height: parent.height
      radius: root.cardRadius
      color: Theme.surface
      clip: true

      Column {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 14

        Text {
          text: "Settings"
          color: Theme.text
          font.pixelSize: 21
          font.bold: true
          leftPadding: 8
          bottomPadding: 8
        }

        Repeater {
          model: ["Home", "Display", "Audio", "Wi-Fi", "Bluetooth", "Power", "Apps", "Activity"]
          delegate: Rectangle {
            id: tabRow
            required property string modelData
            width: sidebar.width - 32
            height: 42
            radius: Motion.controlRadius
            color: root.activeTab === modelData ? Theme.overlay
                 : tabMouse.containsMouse ? Theme.tint(0.18) : "transparent"
            Row {
              anchors { left: parent.left; leftMargin: 11; verticalCenter: parent.verticalCenter }
              spacing: 11
              Glyph {
                name: root.tabIcon(tabRow.modelData)
                color: root.activeTab === tabRow.modelData ? Theme.accent : Theme.subtext
                size: 17
              }
              Text {
                text: tabRow.modelData
                color: Theme.text
                font.pixelSize: 14
              }
            }
            MouseArea {
              id: tabMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.activeTab = tabRow.modelData
            }
          }
        }
      }

      Text {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 18 }
        text: "Arch Linux  ·  Hyprland"
        color: Theme.muted
        font.pixelSize: 11
        elide: Text.ElideRight
      }
    }

    Item {
      id: main
      width: parent.width - sidebar.width
      height: parent.height

      Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: stack.implicitHeight + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
          id: stack
          anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24 }
          spacing: 18

          Item {
            width: parent.width
            height: 40
            Text {
              anchors { left: parent.left; verticalCenter: parent.verticalCenter }
              text: root.activeTab
              color: Theme.text
              font.pixelSize: 24
              font.bold: true
            }
            Text {
              anchors { right: parent.right; verticalCenter: parent.verticalCenter }
              text: Qt.formatDateTime(clock.date, "ddd, dd MMM yyyy  ·  HH:mm")
              color: Theme.subtext
              font.pixelSize: 13
            }
          }

          Loader {
            width: parent.width
            active: root.activeTab === "Home"
            visible: active
            sourceComponent: Component {
              Column {
                spacing: 16

                Rectangle {
                  width: parent.width
                  height: 112
                  radius: root.cardRadius
                  color: Theme.surface
                  Row {
                    anchors { fill: parent; margins: 16 }
                    spacing: 16
                    Rectangle {
                      id: avatarButton
                      width: 76; height: 76; radius: 38
                      anchors.verticalCenter: parent.verticalCenter
                      color: Theme.overlay
                      RoundedImage {
                        id: avatar
                        anchors.fill: parent
                        radius: 38
                        source: root.profilePicture
                        visible: status === Image.Ready
                      }
                      Text {
                        anchors.centerIn: parent
                        visible: avatar.status !== Image.Ready
                        text: root.username.length > 0 ? root.username[0].toUpperCase() : "?"
                        color: Theme.accent
                        font.pixelSize: 30
                        font.bold: true
                      }
                      Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: "#99000000"
                        visible: avatarMouse.containsMouse
                        Text {
                          anchors.centerIn: parent
                          text: "Edit"
                          color: "white"
                          font.pixelSize: 12
                          font.bold: true
                        }
                      }
                      MouseArea {
                        id: avatarMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        Accessible.role: Accessible.Button
                        Accessible.name: "Choose profile picture"
                        onClicked: {
                          root.profilePickerError = ""
                          root.profilePickerOpen = true
                        }
                      }
                    }
                    Column {
                      anchors.verticalCenter: parent.verticalCenter
                      spacing: 4
                      Text { text: root.username; color: Theme.text; font.pixelSize: 21; font.bold: true }
                      Text { text: root.desktopName + " desktop"; color: Theme.subtext; font.pixelSize: 14 }
                      Text { text: root.distroName; color: Theme.muted; font.pixelSize: 12 }
                      Text {
                        visible: root.profilePictureError !== "" || root.profilePickerError !== ""
                        text: root.profilePictureError || root.profilePickerError
                        color: Theme.danger
                        font.pixelSize: 11
                      }
                    }
                    Item { width: parent.width - 440; height: 1 }
                    Image {
                      anchors.verticalCenter: parent.verticalCenter
                      width: 54; height: 54
                      source: Quickshell.iconPath(root.distroId + "-logo", true)
                      sourceSize: Qt.size(108, 108)
                      asynchronous: true
                      visible: status === Image.Ready
                    }
                  }
                }

                Row {
                  width: parent.width
                  spacing: 12
                  InfoCard {
                    width: (parent.width - 24) / 3
                    heading: "BATTERY"
                    value: battery.isPresent ? Math.round(battery.percentage * 100) + "%" : "No battery"
                    detail: battery.state === UPowerDeviceState.Charging ? "Charging"
                          : battery.state === UPowerDeviceState.FullyCharged ? "Fully charged" : "On battery"
                    icon: Icons.battery(battery.isPresent ? Math.round(battery.percentage * 100) : 0,
                                        battery.state === UPowerDeviceState.Charging)
                  }
                  InfoCard {
                    width: (parent.width - 24) / 3
                    heading: "DATE & TIME"
                    value: Qt.formatDateTime(clock.date, "HH:mm")
                    detail: Qt.formatDateTime(clock.date, "dddd, dd MMMM yyyy")
                    icon: Icons.named("calendar")
                  }
                  InfoCard {
                    width: (parent.width - 24) / 3
                    heading: "MEMORY"
                    value: formatBytes(ramUsed) + " used"
                    detail: "of " + formatBytes(ramTotal)
                    icon: "memory"
                  }
                }

                Row {
                  width: parent.width
                  spacing: 12
                  InfoCard {
                    width: (parent.width - 24) / 3
                    heading: "INTERNAL STORAGE"
                    value: storageText
                    detail: "Root filesystem"
                    icon: "storage"
                  }
                  InfoCard {
                    width: (parent.width - 24) / 3
                    heading: "PROCESSOR"
                    value: cpuName
                    detail: "CPU"
                    icon: "cpu"
                  }
                  InfoCard {
                    width: (parent.width - 24) / 3
                    heading: "GRAPHICS"
                    value: gpuName
                    detail: gpuUsage >= 0 ? "GPU " + Math.round(gpuUsage) + "% utilized" : "Utilization unavailable"
                    icon: "gpu"
                  }
                }
              }
            }
          }

          Loader {
            width: parent.width
            active: root.activeTab === "Display"
            visible: active
            sourceComponent: Component {
              Column {
                spacing: 16

                Text {
                  width: parent.width
                  text: "Configure the active monitor. Changes apply to the current Hyprland session."
                  color: Theme.subtext
                  font.pixelSize: 13
                  wrapMode: Text.Wrap
                }

                Row {
                  width: parent.width
                  spacing: 8
                  Repeater {
                    model: root.monitors
                    delegate: ActionButton {
                      required property var modelData
                      label: modelData.name
                      emphasized: modelData.name === root.selectedMonitorName
                      onClicked: root.selectMonitor(modelData.name)
                    }
                  }
                  Text {
                    visible: root.monitors.length === 0
                    text: "No monitor information available from Hyprland."
                    color: Theme.muted
                    font.pixelSize: 13
                  }
                }

                Rectangle {
                  width: parent.width
                  height: displayControls.implicitHeight + 36
                  radius: root.cardRadius
                  color: Theme.surface
                  Column {
                    id: displayControls
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
                    spacing: 14

                    Row {
                      width: parent.width
                      spacing: 12
                      OptionDropdown {
                        id: resolutionDropdown
                        width: (parent.width - 12) / 2
                        title: "RESOLUTION"
                        key: "resolution"
                        options: root.resolutionOptions
                        selected: root.draftResolution
                        expanded: root.displayOpenDropdown === key
                        onToggleRequested: key => root.displayOpenDropdown =
                          root.displayOpenDropdown === key ? "" : key
                        onChosen: value => {
                          root.selectResolution(value)
                          root.displayOpenDropdown = ""
                        }
                      }
                      OptionDropdown {
                        id: refreshDropdown
                        width: (parent.width - 12) / 2
                        title: "REFRESH RATE"
                        key: "refresh"
                        options: root.refreshRateOptions
                        selected: root.draftRefreshRate
                        expanded: root.displayOpenDropdown === key
                        onToggleRequested: key => root.displayOpenDropdown =
                          root.displayOpenDropdown === key ? "" : key
                        onChosen: value => {
                          root.selectRefreshRate(value)
                          root.displayOpenDropdown = ""
                        }
                      }
                    }

                    Item {
                      width: parent.width
                      height: 38
                      Text {
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        text: "Scale"
                        color: Theme.text
                        font.pixelSize: 14
                      }
                      Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 10
                        ActionButton {
                          label: "−"
                          disabled: root.draftScale <= 0.5
                          onClicked: root.draftScale = Math.max(0.5, root.draftScale - 0.25)
                        }
                        Text {
                          anchors.verticalCenter: parent.verticalCenter
                          text: root.draftScale.toFixed(2) + "×"
                          color: Theme.text
                          font.pixelSize: 14
                        }
                        ActionButton {
                          label: "+"
                          disabled: root.draftScale >= 3
                          onClicked: root.draftScale = Math.min(3, root.draftScale + 0.25)
                        }
                      }
                    }

                    Item {
                      width: parent.width
                      height: 38
                      Text {
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        text: "HDR"
                        color: Theme.text
                        font.pixelSize: 14
                      }
                      Text {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: root.selectedMonitor && (root.selectedMonitor.supportsHdr || root.selectedMonitor.hdrSupported)
                          ? (root.draftHdr ? "On" : "Off")
                          : "Unavailable: HDR capability not exposed"
                        color: Theme.muted
                        font.pixelSize: 12
                        elide: Text.ElideRight
                      }
                      SwitchButton {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        visible: !!(root.selectedMonitor && (root.selectedMonitor.supportsHdr || root.selectedMonitor.hdrSupported))
                        checked: root.draftHdr
                        onToggled: root.draftHdr = !root.draftHdr
                      }
                    }
                  }
                }

                Row {
                  width: parent.width
                  spacing: 12
                  ActionButton {
                    label: "Apply"
                    emphasized: true
                    disabled: !root.selectedMonitor || applyMonitorProc.running
                    onClicked: root.applyDisplaySettings()
                  }
                  Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.displayNotice !== ""
                    text: root.displayNotice
                    color: Theme.success
                    font.pixelSize: 12
                  }
                  Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.displayError !== ""
                    width: parent.width - 180
                    text: root.displayError
                    color: Theme.danger
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                  }
                }

                Loader {
                  width: parent.width
                  source: "BrightnessPage.qml"
                }
              }
            }
          }

          Loader {
            width: parent.width
            active: root.activeTab === "Audio"
            visible: active
            sourceComponent: Component {
              Column {
                spacing: 14
                Text { text: "Sound devices"; color: Theme.subtext; font.pixelSize: 13 }
                PillSlider {
                  width: parent.width
                  icon: Icons.volume(Audio.volume, Audio.muted)
                  label: "Output volume"
                  value: Audio.volume
                  dim: Audio.muted
                  valueText: Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"
                  onMoved: v => Audio.setVolume(v)
                  onIconClicked: Audio.toggleMute()
                }
                DeviceDropdown {
                  width: parent.width
                  title: "OUTPUT DEVICE"
                  devices: Audio.outputs
                  current: Audio.sink
                  expanded: root.audioOpenList === "output"
                  onToggled: root.audioOpenList = root.audioOpenList === "output" ? "" : "output"
                  onChosen: device => { Audio.setOutput(device); root.audioOpenList = "" }
                }
                Text {
                  text: "SOUND CARD PROFILES"
                  color: Theme.muted
                  font.pixelSize: 11
                  font.bold: true
                }
                Text {
                  width: parent.width
                  text: "Built-in speakers can be hidden when the sound card is using an HDMI-only profile. Choose an analog profile to enable laptop speakers."
                  color: Theme.subtext
                  font.pixelSize: 12
                  wrapMode: Text.Wrap
                }
                Text {
                  visible: Audio.cardProfileError !== ""
                  text: Audio.cardProfileError
                  color: Theme.danger
                  font.pixelSize: 12
                  wrapMode: Text.Wrap
                }
                Repeater {
                  model: Audio.cards
                  delegate: Rectangle {
                    id: soundCard
                    required property var modelData
                    width: parent.width
                    height: cardColumn.implicitHeight + 24
                    radius: root.cardRadius
                    color: Theme.surface
                    Column {
                      id: cardColumn
                      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                      spacing: 8
                      Text {
                        width: parent.width
                        text: soundCard.modelData.description
                        color: Theme.text
                        font.pixelSize: 13
                        font.bold: true
                        elide: Text.ElideRight
                      }
                      Flow {
                        width: parent.width
                        spacing: 6
                        Repeater {
                          model: soundCard.modelData.profiles
                          delegate: ActionButton {
                            required property var modelData
                            label: modelData.description
                            emphasized: modelData.name === soundCard.modelData.activeProfile
                            disabled: modelData.name === soundCard.modelData.activeProfile
                            onClicked: Audio.setCardProfile(soundCard.modelData.name, modelData.name)
                          }
                        }
                      }
                    }
                  }
                }
                DeviceDropdown {
                  width: parent.width
                  title: "INPUT DEVICE"
                  devices: Audio.inputs
                  current: Audio.source
                  expanded: root.audioOpenList === "input"
                  onToggled: root.audioOpenList = root.audioOpenList === "input" ? "" : "input"
                  onChosen: device => { Audio.setInput(device); root.audioOpenList = "" }
                }
                Text {
                  visible: !Audio.available
                  text: "No PipeWire audio output is available."
                  color: Theme.muted
                  font.pixelSize: 13
                }
              }
            }
          }

          Loader {
            width: parent.width
            active: root.activeTab === "Wi-Fi"
            visible: active
            source: "WifiPage.qml"
          }

          Loader {
            width: parent.width
            active: root.activeTab === "Bluetooth"
            visible: active
            source: "BluetoothPage.qml"
            onLoaded: item.embedded = true
          }

          Loader {
            width: parent.width
            active: root.activeTab === "Power"
            visible: active
            sourceComponent: Component {
              Column {
                spacing: 14

                Row {
                  width: parent.width
                  spacing: 12
                  InfoCard {
                    width: (parent.width - 12) / 2
                    heading: "BATTERY"
                    value: root.battery.isPresent ? Math.round(root.battery.percentage * 100) + "%" : "No battery detected"
                    detail: root.battery.state === UPowerDeviceState.Charging ? "Charging"
                          : root.battery.state === UPowerDeviceState.FullyCharged ? "Fully charged" : "Discharging"
                    icon: Icons.battery(root.battery.isPresent ? Math.round(root.battery.percentage * 100) : 0,
                                        root.battery.state === UPowerDeviceState.Charging)
                  }
                  InfoCard {
                    width: (parent.width - 12) / 2
                    heading: root.battery.state === UPowerDeviceState.Charging ? "TIME TO FULL" : "TIME REMAINING"
                    value: !root.battery.isPresent ? "Unavailable"
                         : root.battery.state === UPowerDeviceState.FullyCharged ? "Fully charged"
                         : root.battery.state === UPowerDeviceState.Charging
                           ? (root.battery.timeToFull > 0 ? root.duration(root.battery.timeToFull) : "Estimating...")
                           : (root.battery.timeToEmpty > 0 ? root.duration(root.battery.timeToEmpty) : "Estimating...")
                    detail: "Estimate provided by UPower"
                    icon: Icons.named("calendar")
                  }
                }

                Rectangle {
                  width: parent.width
                  height: 202
                  radius: root.cardRadius
                  color: Theme.surface
                  Column {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                    spacing: 8
                    Text { text: "BATTERY CHARGE RANGE"; color: Theme.text; font.pixelSize: 14; font.bold: true }
                    Text {
                      width: parent.width
                      text: root.chargeStartPath && root.chargeEndPath
                        ? "Start charging at or below " + root.draftChargeStart + "%; stop at "
                          + root.draftChargeEnd + "%. Currently set: " + root.chargeStart + "% / "
                          + root.chargeEnd + "%. The laptop should use adapter power while charging is paused."
                        : "This laptop does not expose both charge start and stop controls."
                      color: Theme.subtext
                      font.pixelSize: 12
                      wrapMode: Text.Wrap
                    }
                    Row {
                      width: parent.width
                      spacing: 14
                      Text {
                        width: 118
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Minimum: " + root.draftChargeStart + "%"
                        color: Theme.text
                        font.pixelSize: 13
                      }
                      ActionButton {
                        label: "−"
                        disabled: !root.chargeStartPath || root.draftChargeStart <= 0
                        onClicked: root.draftChargeStart = Math.max(0, root.draftChargeStart - 5)
                      }
                      ActionButton {
                        label: "+"
                        disabled: !root.chargeStartPath || root.draftChargeStart >= 99
                        onClicked: root.draftChargeStart = Math.min(99, root.draftChargeStart + 5)
                      }
                      Text {
                        width: 118
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Maximum: " + root.draftChargeEnd + "%"
                        color: Theme.text
                        font.pixelSize: 13
                      }
                      ActionButton {
                        label: "−"
                        disabled: !root.chargeEndPath || root.draftChargeEnd <= 2
                        onClicked: root.draftChargeEnd = Math.max(2, root.draftChargeEnd - 5)
                      }
                      ActionButton {
                        label: "+"
                        disabled: !root.chargeEndPath || root.draftChargeEnd >= 100
                        onClicked: root.draftChargeEnd = Math.min(100, root.draftChargeEnd + 5)
                      }
                    }
                    ActionButton {
                      label: "Apply charge range"
                      emphasized: true
                      disabled: !root.chargeStartPath || !root.chargeEndPath
                        || root.draftChargeStart >= root.draftChargeEnd || setChargeLimitProc.running
                      onClicked: root.applyChargeThresholds()
                    }
                  }
                }

                Rectangle {
                  width: parent.width
                  height: 126
                  radius: root.cardRadius
                  color: Theme.surface
                  Column {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                    spacing: 10
                    Text { text: "POWER PROFILE"; color: Theme.text; font.pixelSize: 14; font.bold: true }
                    Row {
                      spacing: 8
                      Repeater {
                        model: Power.profiles
                        delegate: ActionButton {
                          required property var modelData
                          label: modelData.name
                          emphasized: Power.current === modelData.id
                          disabled: !Power.available
                          onClicked: Power.set(modelData.id)
                        }
                      }
                    }
                    Text {
                      width: parent.width
                      text: Power.available ? "Managed by TLP power profiles."
                        : "TLP power profiles are unavailable. Enable the tlp-pd service to use them."
                      color: Theme.muted
                      font.pixelSize: 12
                      wrapMode: Text.Wrap
                    }
                  }
                }

                Rectangle {
                  width: parent.width
                  height: 154
                  radius: root.cardRadius
                  color: Theme.surface
                  Column {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                    spacing: 10
                    Text { text: "POWER BUTTON"; color: Theme.text; font.pixelSize: 14; font.bold: true }
                    Text {
                      width: parent.width
                      text: root.powerButtonAction === "" ? "No power-button override has been saved here; system configuration applies."
                        : "Selected action: " + root.powerButtonAction
                      color: Theme.subtext
                      font.pixelSize: 12
                    }
                    Row {
                      spacing: 8
                      Repeater {
                        model: [
                          { id: "suspend", name: "Suspend" },
                          { id: "hibernate", name: "Hibernate" },
                          { id: "poweroff", name: "Power off" },
                          { id: "ignore", name: "Do nothing" }
                        ]
                        delegate: ActionButton {
                          required property var modelData
                          label: modelData.name
                          emphasized: root.powerButtonAction === modelData.id
                          onClicked: root.powerButtonAction = modelData.id
                        }
                      }
                      ActionButton {
                        label: "Save"
                        emphasized: true
                        disabled: root.powerButtonAction === "" || powerButtonProc.running
                        onClicked: root.applyPowerButtonAction()
                      }
                    }
                    Text {
                      width: parent.width
                      text: "Saving requires authorization and takes effect after reboot."
                      color: Theme.muted
                      font.pixelSize: 11
                    }
                  }
                }

                Text {
                  width: parent.width
                  visible: root.powerNotice !== ""
                  text: root.powerNotice
                  color: Theme.success
                  font.pixelSize: 12
                  wrapMode: Text.Wrap
                }
                Text {
                  width: parent.width
                  visible: root.powerError !== ""
                  text: root.powerError
                  color: Theme.danger
                  font.pixelSize: 12
                  wrapMode: Text.Wrap
                }
              }
            }
          }

          Loader {
            width: parent.width
            active: root.activeTab === "Apps"
            visible: active
            sourceComponent: Component {
              Column {
                spacing: 12

                Item {
                  width: parent.width
                  height: 42
                  Rectangle {
                    anchors.fill: parent
                    radius: Motion.controlRadius
                    color: Theme.surface
                    TextInput {
                      id: appSearch
                      anchors.fill: parent
                      anchors.leftMargin: 12
                      anchors.rightMargin: 12
                      verticalAlignment: TextInput.AlignVCenter
                      color: Theme.text
                      font.pixelSize: 14
                      onTextChanged: root.searchText = text
                    }
                    Text {
                      anchors.fill: appSearch
                      verticalAlignment: Text.AlignVCenter
                      text: "Search installed applications..."
                      color: Theme.muted
                      font.pixelSize: 14
                      visible: appSearch.text === ""
                    }
                  }
                  ActionButton {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 8 }
                    label: "Refresh"
                    onClicked: root.refreshApps()
                  }
                }

                Text {
                  visible: !root.flatpakAvailable
                  text: "Flatpak is not installed or its app list could not be read."
                  color: Theme.muted
                  font.pixelSize: 12
                }
                Text {
                  width: parent.width
                  visible: root.appError !== ""
                  text: root.appError
                  color: Theme.danger
                  font.pixelSize: 12
                  wrapMode: Text.Wrap
                }
                Text {
                  width: parent.width
                  visible: root.appNotice !== ""
                  text: root.appNotice
                  color: Theme.success
                  font.pixelSize: 12
                }
                Text {
                  visible: root.appEntries.length === 0
                  text: "No matching applications."
                  color: Theme.muted
                  font.pixelSize: 13
                }
                Repeater {
                  model: root.appEntries
                  delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    width: parent.width
                    height: 56
                    radius: root.cardRadius
                    color: Theme.surface

                    Column {
                      anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 14; right: removeButton.left; rightMargin: 8 }
                      spacing: 3
                      Text {
                        width: parent.width
                        text: appRow.modelData.name
                        color: Theme.text
                        font.pixelSize: 13
                        font.bold: true
                        elide: Text.ElideRight
                      }
                      Text {
                        width: parent.width
                        text: appRow.modelData.detail
                        color: Theme.muted
                        font.pixelSize: 11
                        elide: Text.ElideRight
                      }
                    }
                    ActionButton {
                      id: removeButton
                      anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 10 }
                      label: "Remove"
                      onClicked: root.askRemove(appRow.modelData)
                    }
                  }
                }
              }
            }
          }

          Loader {
            width: parent.width
            active: root.activeTab === "Activity"
            visible: active
            sourceComponent: Component {
              Column {
                spacing: 14
                Text {
                  width: parent.width
                  text: "Live system activity. GPU and storage utilization depend on telemetry exposed by the device."
                  color: Theme.subtext
                  font.pixelSize: 13
                  wrapMode: Text.Wrap
                }
                Row {
                  width: parent.width
                  spacing: 12
                  MetricCard {
                    width: (parent.width - 12) / 2
                    heading: "CPU"
                    valueText: Math.round(root.cpuUsage) + "%"
                    detail: "Processor utilization"
                    level: root.cpuUsage
                    samples: root.cpuHistory
                  }
                  MetricCard {
                    width: (parent.width - 12) / 2
                    heading: "GPU"
                    valueText: root.gpuUsage >= 0 ? Math.round(root.gpuUsage) + "%" : "Unavailable"
                    detail: root.gpuUsage >= 0 ? root.gpuName : "Driver provides no utilization telemetry"
                    level: root.gpuUsage
                    samples: root.gpuHistory
                  }
                }
                Row {
                  width: parent.width
                  spacing: 12
                  MetricCard {
                    width: (parent.width - 12) / 2
                    heading: "STORAGE I/O"
                    valueText: formatBytes(root.diskReadRate + root.diskWriteRate) + "/s"
                    detail: "Read " + formatBytes(root.diskReadRate) + "/s  ·  Write " + formatBytes(root.diskWriteRate) + "/s"
                    level: Math.min(100, (root.diskReadRate + root.diskWriteRate) / 1048576 * 10)
                    samples: root.diskHistory
                  }
                  MetricCard {
                    width: (parent.width - 12) / 2
                    heading: "NETWORK"
                    valueText: formatBytes(root.networkDownRate + root.networkUpRate) + "/s"
                    detail: "↓ " + formatBytes(root.networkDownRate) + "/s  ·  ↑ " + formatBytes(root.networkUpRate) + "/s"
                    level: Math.min(100, (root.networkDownRate + root.networkUpRate) / 1048576 * 10)
                    samples: root.networkHistory
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  Rectangle {
    anchors.fill: parent
    visible: root.pendingApp !== null
    z: 10
    radius: Motion.panelRadius
    color: "#99000000"
    MouseArea { anchors.fill: parent }

    Rectangle {
      anchors.centerIn: parent
      width: Math.min(420, parent.width - 40)
      height: 200
      radius: Motion.panelInner(20)
      color: Theme.surface
      Column {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 12
        Text { text: "Remove application?"; color: Theme.text; font.pixelSize: 19; font.bold: true }
        Text {
          width: parent.width
          text: root.pendingApp ? root.pendingApp.name + " will be removed." : ""
          color: Theme.subtext
          font.pixelSize: 14
          wrapMode: Text.Wrap
        }
        Text {
          width: parent.width
          visible: root.pendingApp && root.pendingApp.kind === "appimage"
          text: "The AppImage and its registered launcher will be moved to Trash."
          color: Theme.muted
          font.pixelSize: 12
          wrapMode: Text.Wrap
        }
        Row {
          anchors.right: parent.right
          spacing: 8
          ActionButton { label: "Cancel"; onClicked: root.pendingApp = null }
          ActionButton {
            label: "Remove"
            emphasized: true
            onClicked: root.removeApp(root.pendingApp)
          }
        }
      }
    }
  }

  Component.onCompleted: profilePictureLoadProc.running = true

  FolderListModel {
    id: profilePicturesFolder
    folder: "file://" + Quickshell.env("HOME") + "/Pictures/pfp"
    nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp",
                  "*.PNG", "*.JPG", "*.JPEG", "*.WEBP", "*.BMP"]
    showDirs: false
  }

  Rectangle {
    anchors.fill: parent
    z: 30
    radius: Motion.panelRadius
    visible: root.profilePickerOpen || root.profilePickerProgress > 0.01
    color: Qt.rgba(0, 0, 0, 0.68 * root.profilePickerProgress)

    MouseArea {
      anchors.fill: parent
      onClicked: root.profilePickerOpen = false
    }

    Rectangle {
      id: profilePickerCard
      anchors.centerIn: parent
      width: Math.min(parent.width - 48, 760)
      height: Math.min(parent.height - 48, 560)
      radius: 16
      color: Theme.surface
      border.width: 1
      border.color: Theme.overlay
      scale: 0.92 + 0.08 * root.profilePickerProgress
      opacity: root.profilePickerProgress
      clip: true

      MouseArea { anchors.fill: parent }

      Column {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12

        Item {
          width: parent.width
          height: 48
          Column {
            anchors { left: parent.left; right: closePicker.left; verticalCenter: parent.verticalCenter }
            spacing: 3
            Text {
              text: "Choose profile picture"
              color: Theme.text
              font.pixelSize: 20
              font.bold: true
            }
            Text {
              text: "~/Pictures/pfp"
              color: Theme.muted
              font.pixelSize: 12
            }
          }
          ActionButton {
            id: closePicker
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            label: "Close"
            onClicked: root.profilePickerOpen = false
          }
        }

        Text {
          width: parent.width
          visible: root.profilePickerError !== ""
          text: root.profilePickerError
          color: Theme.danger
          font.pixelSize: 12
          wrapMode: Text.Wrap
        }

        Text {
          width: parent.width
          visible: profilePicturesFolder.count === 0
          text: "No pictures found. Add PNG, JPG, JPEG, WEBP or BMP images to ~/Pictures/pfp."
          color: Theme.muted
          font.pixelSize: 13
          wrapMode: Text.Wrap
        }

        GridView {
          id: profilePicturesGrid
          width: parent.width
          height: Math.max(0, parent.height - (root.profilePickerError === "" ? 68 : 92))
          clip: true
          cellWidth: 172
          cellHeight: 172
          model: root.profilePickerOpen || root.profilePickerProgress > 0.01 ? profilePicturesFolder : null
          boundsBehavior: Flickable.StopAtBounds

          delegate: Rectangle {
            id: pictureTile
            required property string filePath
            required property string fileName
            width: profilePicturesGrid.cellWidth - 12
            height: profilePicturesGrid.cellHeight - 12
            radius: Motion.innerRadius(profilePickerCard.radius, 18, Motion.controlRadius)
            color: Theme.overlay
            clip: true

            RoundedImage {
              anchors.fill: parent
              radius: pictureTile.radius
              source: "file://" + pictureTile.filePath
            }
            Rectangle {
              anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
              height: 34
              color: "#99000000"
              Text {
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: Text.AlignVCenter
                text: pictureTile.fileName
                color: "white"
                font.pixelSize: 11
                elide: Text.ElideMiddle
              }
            }
            Rectangle {
              anchors.fill: parent
              radius: parent.radius
              color: "transparent"
              border.width: pictureMouse.containsMouse ? 3 : 0
              border.color: Theme.accent
            }
            MouseArea {
              id: pictureMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.saveProfilePicture(pictureTile.filePath)
            }
          }
        }
      }
    }
  }

  focus: Visibilities.settings
  Connections {
    id: opened2
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened2.onSettingsChanged)
    function onSettingsChanged() {
      if (Visibilities.settings) Qt.callLater(() => root.forceActiveFocus())
    }
  }

  Keys.onEscapePressed: {
    if (profilePickerOpen) profilePickerOpen = false
    else Visibilities.back()
  }
}
