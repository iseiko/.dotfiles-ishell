import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.UPower

// A settings center for the current Arch Linux + Hyprland setup.
Item {
  id: root

  implicitWidth: 1040
  implicitHeight: 780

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
  }

  readonly property var selectedMonitor: {
    for (const monitor of monitors) {
      if (monitor.name === selectedMonitorName) return monitor
    }

    return monitors.length > 0 ? monitors[0] : null
  }
  readonly property var modeOptions: selectedMonitor && Array.isArray(selectedMonitor.availableModes)
    ? selectedMonitor.availableModes : []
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
    const monitor = selectedMonitor
    if (!monitor) return
    draftMode = monitor.width + "x" + monitor.height + "@"
      + Number(monitor.refreshRate).toFixed(2) + "Hz"
    draftScale = Number(monitor.scale)
    draftHdr = monitor.cm === "hdr"
    displayError = ""
  }

  function cycleMode(direction) {
    if (modeOptions.length === 0) return
    const current = modeOptions.indexOf(draftMode)
    const next = current < 0 ? 0 : (current + direction + modeOptions.length) % modeOptions.length
    draftMode = modeOptions[next]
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
      "Apps": Icons.apps, "Activity": Icons.named("settings")
    }
    return icons[tab] || Icons.apps
  }

  SystemClock {
    id: clock
    precision: SystemClock.Seconds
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
    running: Visibilities.settings
    onTriggered: {
      if (!cpuProc.running) cpuProc.running = true
      if (!gpuProc.running) gpuProc.running = true
      if (!diskProc.running) diskProc.running = true
      if (!networkProc.running) networkProc.running = true
      if (!memoryProc.running) memoryProc.running = true
      if (!storageProc.running) storageProc.running = true
    }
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
    interval: 1000
    running: Visibilities.settings
    onTriggered: root.refreshMonitors()
  }
  Connections {
    target: Visibilities
    function onSettingsChanged() {
      if (Visibilities.settings) {
        root.refreshMonitors()
        root.refreshApps()
        if (root.activeTab === "Bluetooth" && Bluetooth.defaultAdapter)
          Bluetooth.defaultAdapter.discovering = Bluetooth.defaultAdapter.enabled
      } else if (!Visibilities.bluetooth && Bluetooth.defaultAdapter) {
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
    radius: 10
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
    radius: 16
    color: Theme.surface
    Text {
      anchors { left: parent.left; top: parent.top; leftMargin: 14; topMargin: 12 }
      text: parent.icon
      color: Theme.accent
      font.pixelSize: 19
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
    property string heading: ""
    property string valueText: ""
    property string detail: ""
    property real level: 0
    property var samples: []
    implicitWidth: 300
    implicitHeight: 190
    radius: 16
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
        const data = parent.samples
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
      Connections {
        target: parent
        function onSamplesChanged() { chart.requestPaint() }
      }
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

  Rectangle {
    anchors.fill: parent
    radius: 28
    color: Theme.base
    border.width: 1
    border.color: Theme.overlay
    clip: true
  }

  Row {
    anchors.fill: parent

    Rectangle {
      id: sidebar
      width: 210
      height: parent.height
      color: Theme.surface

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
          model: ["Home", "Display", "Audio", "Wi-Fi", "Bluetooth", "Apps", "Activity"]
          delegate: Rectangle {
            id: tabRow
            required property string modelData
            width: sidebar.width - 32
            height: 42
            radius: 10
            color: root.activeTab === modelData ? Theme.overlay
                 : tabMouse.containsMouse ? Theme.tint(0.18) : "transparent"
            Row {
              anchors { left: parent.left; leftMargin: 11; verticalCenter: parent.verticalCenter }
              spacing: 11
              Text {
                text: root.tabIcon(tabRow.modelData)
                color: root.activeTab === tabRow.modelData ? Theme.accent : Theme.subtext
                font.pixelSize: 17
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
        contentHeight: stack.implicitHeight + 40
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

          Column {
            width: parent.width
            spacing: 16
            visible: root.activeTab === "Home"

            Rectangle {
              width: parent.width
              height: 112
              radius: 16
              color: Theme.surface
              Row {
                anchors { fill: parent; margins: 16 }
                spacing: 16
                Rectangle {
                  width: 76; height: 76; radius: 38
                  anchors.verticalCenter: parent.verticalCenter
                  color: Theme.overlay
                  RoundedImage {
                    id: avatar
                    anchors.fill: parent
                    radius: 38
                    source: "file://" + Quickshell.env("HOME") + "/.face"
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
                }
                Column {
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 4
                  Text { text: root.username; color: Theme.text; font.pixelSize: 21; font.bold: true }
                  Text { text: root.desktopName + " desktop"; color: Theme.subtext; font.pixelSize: 14 }
                  Text { text: root.distroName; color: Theme.muted; font.pixelSize: 12 }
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
                icon: "󰍛"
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
                icon: "󰋊"
              }
              InfoCard {
                width: (parent.width - 24) / 3
                heading: "PROCESSOR"
                value: cpuName
                detail: "CPU"
                icon: "󰻠"
              }
              InfoCard {
                width: (parent.width - 24) / 3
                heading: "GRAPHICS"
                value: gpuName
                detail: gpuUsage >= 0 ? "GPU " + Math.round(gpuUsage) + "% utilized" : "Utilization unavailable"
                icon: "󰢮"
              }
            }
          }

          Column {
            width: parent.width
            spacing: 16
            visible: root.activeTab === "Display"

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
              height: 204
              radius: 16
              color: Theme.surface
              Column {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
                spacing: 14

                Item {
                  width: parent.width
                  height: 38
                  Text {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "Resolution & refresh rate"
                    color: Theme.text
                    font.pixelSize: 14
                  }
                  Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    ActionButton { label: "‹"; onClicked: root.cycleMode(-1); disabled: root.modeOptions.length < 2 }
                    Text {
                      anchors.verticalCenter: parent.verticalCenter
                      text: root.draftMode || "Unavailable"
                      color: Theme.subtext
                      font.pixelSize: 13
                    }
                    ActionButton { label: "›"; onClicked: root.cycleMode(1); disabled: root.modeOptions.length < 2 }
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
                    visible: root.selectedMonitor && (root.selectedMonitor.supportsHdr || root.selectedMonitor.hdrSupported)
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

            BrightnessPopup {
              width: parent.width
              visible: true
            }
          }

          Column {
            width: parent.width
            spacing: 14
            visible: root.activeTab === "Audio"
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

          WifiPopup {
            width: parent.width
            visible: root.activeTab === "Wi-Fi"
          }

          BluetoothPopup {
            width: parent.width
            visible: root.activeTab === "Bluetooth"
          }

          Column {
            width: parent.width
            spacing: 12
            visible: root.activeTab === "Apps"

            Item {
              width: parent.width
              height: 42
              Rectangle {
                anchors.fill: parent
                radius: 10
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
                radius: 11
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

          Column {
            width: parent.width
            spacing: 14
            visible: root.activeTab === "Activity"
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

  Rectangle {
    anchors.fill: parent
    visible: root.pendingApp !== null
    z: 10
    color: "#99000000"
    MouseArea { anchors.fill: parent }

    Rectangle {
      anchors.centerIn: parent
      width: Math.min(420, parent.width - 40)
      height: 200
      radius: 18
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

  Component.onCompleted: {
    refreshMonitors()
    refreshApps()
    if (cpuProc.running === false) cpuProc.running = true
    if (gpuProc.running === false) gpuProc.running = true
    if (diskProc.running === false) diskProc.running = true
    if (networkProc.running === false) networkProc.running = true
  }

  focus: Visibilities.settings
  Connections {
    target: Visibilities
    function onSettingsChanged() {
      if (Visibilities.settings) Qt.callLater(() => root.forceActiveFocus())
    }
  }

  Keys.onEscapePressed: Visibilities.back()
}
