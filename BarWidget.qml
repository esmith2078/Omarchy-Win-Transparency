import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

BarWidget {
  id: root

  moduleName: "io.github.esmith2078.win-alpha"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool popupOpen: false
  readonly property alias opened: root.popupOpen

  property bool hasFocusedWindow: false
  property string focusedAddress: ""
  property string focusedClass: ""
  property string focusedTitle: ""
  property real activeOpacity: 1.0
  property real inactiveOpacity: 1.0
  property string sourceTier: "theme"
  property bool themeSync: true
  property var globalDefaults: Model.defaultGlobalDefaults()
  property var rules: []
  property string omarchyMode: "transparent"

  property string statusMessage: ""
  property bool statusIsError: false
  property bool busy: false

  property real _pendingWheelDelta: 0
  property var _cliQueue: []
  property bool _cliRunning: false
  property string _activeJobTag: ""
  property bool _activeJobIsMutation: false

  readonly property string cliPath: {
    var url = String(Qt.resolvedUrl("bin/omarchy-win-transparency"))
    if (url.indexOf("file://") === 0) {
      return decodeURIComponent(url.substring(7))
    }
    return url
  }

  readonly property bool isLeader: {
    if (!bar || typeof bar.moduleWidgets !== "function") return true
    var items = bar.moduleWidgets(moduleName)
    return !items || items.length === 0 || items[0] === root
  }

  readonly property string iconGlyph: "\u{F00B5}"

  Commons.Translations {
    id: stringsCatalog
    directory: Qt.resolvedUrl("i18n")
  }

  function open() {
    popupOpen = true
    refreshStatus()
  }

  function close() {
    popupOpen = false
  }

  function toggle() {
    if (popupOpen) close()
    else open()
  }

  function showStatus(msg, isError) {
    statusMessage = Model.sanitizePlainText(msg, 120)
    statusIsError = !!isError
    statusClearTimer.restart()
  }

  function refreshStatus() {
    enqueueCli(["status", "--json"], false, "status")
  }

  function runCli(args, isMutation, tag) {
    enqueueCli(args, !!isMutation, tag || "cmd")
  }

  function enqueueCli(args, isMutation, tag) {
    if (!Array.isArray(args) || args.length === 0) return
    if (!isMutation && tag === "status") {
      // Coalesce duplicate status refreshes already queued.
      for (var i = 0; i < _cliQueue.length; i++) {
        if (_cliQueue[i].tag === "status") return
      }
    }
    var nextQueue = _cliQueue.slice()
    nextQueue.push({
      args: args.slice(),
      isMutation: !!isMutation,
      tag: String(tag || "cmd")
    })
    _cliQueue = nextQueue
    pumpCliQueue()
  }

  function pumpCliQueue() {
    if (_cliRunning || _cliQueue.length === 0) return
    var nextQueue = _cliQueue.slice()
    var job = nextQueue.shift()
    _cliQueue = nextQueue
    _cliRunning = true
    _activeJobTag = job.tag
    _activeJobIsMutation = job.isMutation
    root.busy = job.isMutation

    var cmd = [root.cliPath]
    for (var i = 0; i < job.args.length; i++) cmd.push(String(job.args[i]))
    cliProcess.command = cmd
    cliProcess.running = true
  }

  function applyParsedStatus(parsed, tag, isMutation) {
    root.themeSync = parsed.themeSync
    root.globalDefaults = parsed.globalDefaults
    root.rules = parsed.rules
    root.omarchyMode = parsed.omarchyMode

    if (parsed.window && parsed.window.address) {
      root.hasFocusedWindow = true
      root.focusedAddress = parsed.window.address
      root.focusedClass = parsed.window.class
      root.focusedTitle = parsed.window.title
      root.activeOpacity = parsed.active
      root.inactiveOpacity = parsed.inactive
      root.sourceTier = parsed.source
    } else if (tag === "status" || tag === "set" || tag === "step" || tag === "toggle-solid" || tag === "reset") {
      root.hasFocusedWindow = false
      root.focusedAddress = ""
      root.focusedClass = ""
      root.focusedTitle = ""
      root.activeOpacity = 1.0
      root.inactiveOpacity = 1.0
      root.sourceTier = "theme"
    }

    if (!parsed.ok && parsed.error !== "" && isMutation) {
      showStatus(parsed.error, true)
    } else if (isMutation) {
      if (tag === "set" || tag === "step") showStatus(stringsCatalog.t("status.updated"), false)
      else if (tag === "toggle-solid") showStatus(stringsCatalog.t("status.solidToggled"), false)
      else if (tag === "reset") showStatus(stringsCatalog.t("status.reset").arg(stringsCatalog.t("panel.source." + root.sourceTier)), false)
      else if (tag === "rule-add") showStatus(stringsCatalog.t("status.ruleAdded").arg(root.focusedClass || ""), false)
      else if (tag === "rule-remove") showStatus(stringsCatalog.t("status.ruleRemoved").arg(root.focusedClass || ""), false)
      else if (tag === "global-set") showStatus(stringsCatalog.t("status.globalSaved"), false)
      else if (tag === "theme-sync") showStatus(stringsCatalog.t(root.themeSync ? "status.themeSyncOn" : "status.themeSyncOff"), false)
    }
  }

  function sourceLabel(tier) {
    if (tier === "session") return stringsCatalog.t("panel.source.session")
    if (tier === "rule") return stringsCatalog.t("panel.source.rule")
    if (tier === "global") return stringsCatalog.t("panel.source.global")
    return stringsCatalog.t("panel.source.theme")
  }

  function buildTooltipText() {
    if (!root.hasFocusedWindow) {
      return stringsCatalog.t("widget.tooltip.empty")
    }
    var safeClass = Model.sanitizePlainText(root.focusedClass || "window", 48)
    var safeTitle = Model.sanitizePlainText(root.focusedTitle || "", 64)
    var actPct = Commons.I18n.formatNumber(Model.toPercent(root.activeOpacity), 0)
    var inactPct = Commons.I18n.formatNumber(Model.toPercent(root.inactiveOpacity), 0)
    var src = root.sourceLabel(root.sourceTier)
    if (safeTitle !== "") {
      return stringsCatalog.t("widget.tooltip.window").arg(safeClass).arg(safeTitle).arg(actPct).arg(inactPct).arg(src)
    }
    return stringsCatalog.t("widget.tooltip.windowNoTitle").arg(safeClass).arg(actPct).arg(inactPct).arg(src)
  }

  function buildButtonLabel() {
    var pct = root.hasFocusedWindow
      ? Commons.I18n.formatNumber(Model.toPercent(root.activeOpacity), 0) + "%"
      : stringsCatalog.t("widget.label.empty")
    if (root.vertical) {
      return root.iconGlyph + "\n" + pct
    }
    return root.iconGlyph + " " + pct
  }

  Process {
    id: cliProcess
    running: false

    stdout: StdioCollector {
      id: stdoutCollector
    }

    onExited: function(exitCode) {
      var raw = stdoutCollector.text
      var tag = root._activeJobTag
      var isMutation = root._activeJobIsMutation
      root._cliRunning = false
      root.busy = false

      if (raw && raw.trim().length > 0) {
        var parsed = Model.parseStatusJson(raw)
        root.applyParsedStatus(parsed, tag, isMutation)
      } else if (exitCode !== 0 && isMutation) {
        root.showStatus(stringsCatalog.t("status.error.generic"), true)
      }

      if (isMutation && tag !== "apply-window" && tag !== "prune-window") {
        root.broadcast("refreshStatus")
      }
      root.pumpCliQueue()
    }
  }

  Timer {
    id: wheelDebounceTimer
    interval: 60
    repeat: false
    onTriggered: {
      var delta = Math.round(root._pendingWheelDelta * 100) / 100
      root._pendingWheelDelta = 0
      if (delta === 0) return
      var signed = (delta > 0 ? "+" : "") + delta.toFixed(2)
      root.runCli(["step", signed, "--json"], true, "step")
    }
  }

  Timer {
    id: activeRefreshDebounce
    interval: 50
    repeat: false
    onTriggered: root.refreshStatus()
  }

  Timer {
    id: themeSyncDebounce
    interval: 250
    repeat: false
    onTriggered: {
      if (root.themeSync && root.isLeader) {
        root.runCli(["reapply", "--json"], false, "reapply")
      }
    }
  }

  Timer {
    id: statusClearTimer
    interval: 4000
    repeat: false
    onTriggered: {
      root.statusMessage = ""
      root.statusIsError = false
    }
  }

  Commons.ShellIpc {
    target: root.moduleName

    function toggle(): void {
      root.toggle()
    }
    function open(): void {
      root.open()
    }
    function close(): void {
      root.broadcast("close")
    }
    function refresh(): void {
      root.broadcast("refreshStatus")
    }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!event) return
      var name = String(event.name || "")
      var data = String(event.data || "")

      if (name === "activewindow" || name === "activewindowv2") {
        activeRefreshDebounce.restart()
        return
      }
      if (!root.isLeader) return

      if (name === "openwindow") {
        var openAddr = Model.normalizeAddress(data.split(",")[0])
        if (openAddr !== "") {
          root.enqueueCli(["apply-window", openAddr, "--json"], true, "apply-window")
          activeRefreshDebounce.restart()
        }
      } else if (name === "windowtitlev2") {
        var titleAddr = Model.normalizeAddress(data.split(",")[0])
        if (titleAddr !== "") {
          root.enqueueCli(["apply-window", titleAddr, "--json"], true, "apply-window")
          activeRefreshDebounce.restart()
        }
      } else if (name === "closewindow") {
        var closeAddr = Model.normalizeAddress(data.split(",")[0])
        if (closeAddr !== "") {
          root.enqueueCli(["prune-window", closeAddr, "--json"], true, "prune-window")
          activeRefreshDebounce.restart()
        }
      }
    }
  }

  Connections {
    target: Commons.Color
    function onShellValuesChanged() {
      themeSyncDebounce.restart()
    }
    function onBackgroundChanged() {
      themeSyncDebounce.restart()
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    foreground: root.bar ? root.bar.barForeground : Commons.Color.foreground
    active: root.sourceTier === "session" && root.activeOpacity >= 0.995
    text: root.buildButtonLabel()
    tooltipText: root.buildTooltipText()

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton || mouseButton === Qt.MiddleButton) {
        root.runCli(["toggle-solid", "--json"], true, "toggle-solid")
      } else {
        root.toggle()
      }
    }

    onWheelMoved: function(delta) {
      if (delta === 0) return
      root._pendingWheelDelta += (delta > 0 ? Model.STEP : -Model.STEP)
      wheelDebounceTimer.restart()
    }
  }

  AlphaPopup {
    id: alphaPopup
    widget: root
    anchorItem: root
    bar: root.bar
    strings: stringsCatalog
  }

  Component.onCompleted: {
    refreshStatus()
  }
}
