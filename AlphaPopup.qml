import QtQuick
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

PopupCard {
  id: root

  property var widget: null
  property var strings: null
  property bool settingsExpanded: false

  property real previewActive: widget ? widget.activeOpacity : 1.0
  property real previewInactive: widget ? widget.inactiveOpacity : 1.0
  property real draftGlobalActive: widget && widget.globalDefaults ? widget.globalDefaults.active : 0.90
  property real draftGlobalInactive: widget && widget.globalDefaults ? widget.globalDefaults.inactive : 0.78

  function t(key) {
    return root.strings ? root.strings.t(key) : key
  }

  function tn(key, count) {
    return root.strings ? root.strings.tn(key, count) : key
  }

  function pctText(val) {
    return t("panel.percent").arg(Commons.I18n.formatNumber(Model.toPercent(val), 0))
  }

  function syncPreviews() {
    if (!widget) return
    if (!activeSlider.dragging && !sliderDebounceTimer.running) {
      previewActive = widget.activeOpacity
    }
    if (!inactiveSlider.dragging && !sliderDebounceTimer.running) {
      previewInactive = widget.inactiveOpacity
    }
    if (!globalActiveSlider.dragging) {
      draftGlobalActive = widget.globalDefaults.active
    }
    if (!globalInactiveSlider.dragging) {
      draftGlobalInactive = widget.globalDefaults.inactive
    }
  }

  function pushWindowOpacity(act, inact) {
    if (!widget || !widget.hasFocusedWindow) return
    var a = Model.clampOpacity(act)
    var i = Model.clampOpacity(inact)
    previewActive = a
    previewInactive = i
    sliderDebounceTimer.restart()
  }

  anchorItem: widget
  owner: widget
  open: widget ? widget.popupOpen : false
  contentWidth: fittedContentWidth(Commons.Style.space(340))
  contentHeight: fittedContentHeight(contentColumn.implicitHeight, Commons.Style.space(560))

  Column {
    id: contentColumn
    width: parent.width
    spacing: Commons.Style.spacing.md

    Connections {
      target: root.widget
      function onActiveOpacityChanged() { root.syncPreviews() }
      function onInactiveOpacityChanged() { root.syncPreviews() }
      function onGlobalDefaultsChanged() { root.syncPreviews() }
      function onPopupOpenChanged() {
        if (root.widget && root.widget.popupOpen) root.syncPreviews()
      }
    }

    Timer {
      id: sliderDebounceTimer
      interval: 60
      repeat: false
      onTriggered: {
        if (!root.widget || !root.widget.hasFocusedWindow) return
        root.widget.runCli([
          "set",
          root.previewActive.toFixed(2),
          root.previewInactive.toFixed(2),
          "--json"
        ], true, "set")
      }
    }

    // 1. Header
    RowLayout {
      width: parent.width
      spacing: Commons.Style.spacing.sm

      Text {
        textFormat: Text.PlainText
        text: root.widget ? root.widget.iconGlyph : "\u{F00B5}"
        color: Commons.Color.accent
        font.family: Commons.Style.font.family
        font.pixelSize: Commons.Style.font.iconLarge
        Layout.alignment: Qt.AlignVCenter
      }

      Column {
        Layout.fillWidth: true
        spacing: Commons.Style.space(1)

        Row {
          spacing: Commons.Style.spacing.sm
          Text {
            textFormat: Text.PlainText
            text: root.t("panel.title")
            color: Commons.Color.popups.text
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.title
            font.bold: true
          }
          Text {
            textFormat: Text.PlainText
            text: root.t("panel.version").arg("0.1.0")
            color: Commons.Color.muted
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption
            anchors.baseline: parent.children[0].baseline
          }
        }

        RowLayout {
          width: parent.width
          spacing: Commons.Style.spacing.sm

          Text {
            textFormat: Text.PlainText
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: {
              if (!root.widget || !root.widget.hasFocusedWindow) return root.t("panel.noFocusedWindow")
              var cls = Model.sanitizePlainText(root.widget.focusedClass || "window", 36)
              var ttl = Model.sanitizePlainText(root.widget.focusedTitle || "", 48)
              return ttl !== "" ? (cls + " \u2014 " + ttl) : cls
            }
            color: Commons.Color.muted
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.bodySmall
          }

          BorderSurface {
            visible: root.widget && root.widget.hasFocusedWindow
            radius: Commons.Style.cornerRadius
            color: Commons.Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent)
            borderSpec: Commons.Border.none()
            leftPadding: Commons.Style.spacing.sm
            rightPadding: Commons.Style.spacing.sm
            topPadding: Commons.Style.space(1)
            bottomPadding: Commons.Style.space(1)
            implicitWidth: tierText.implicitWidth + leftPadding + rightPadding
            implicitHeight: tierText.implicitHeight + topPadding + bottomPadding

            Text {
              id: tierText
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: root.widget ? root.widget.sourceLabel(root.widget.sourceTier) : ""
              color: Commons.Color.accent
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.caption
            }
          }
        }
      }

      Button {
        id: gearBtn
        iconText: "\u{F0493}"
        selected: root.settingsExpanded
        tooltipText: root.t("panel.settings.tooltip")
        horizontalPadding: Commons.Style.spacing.sm
        verticalPadding: Commons.Style.spacing.sm
        Layout.alignment: Qt.AlignVCenter
        onClicked: root.settingsExpanded = !root.settingsExpanded
      }
    }

    PanelSeparator {
      foreground: Commons.Color.popups.text
    }

    // 2. Active & Inactive Sliders
    Column {
      width: parent.width
      spacing: Commons.Style.spacing.sm
      opacity: root.widget && root.widget.hasFocusedWindow ? 1.0 : 0.45
      enabled: root.widget ? root.widget.hasFocusedWindow : false

      // Active row
      RowLayout {
        width: parent.width
        spacing: Commons.Style.spacing.sm

        Text {
          textFormat: Text.PlainText
          text: root.t("panel.activeOpacity")
          color: Commons.Color.popups.text
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.bodySmall
          Layout.preferredWidth: Commons.Style.space(56)
        }

        Button {
          text: "-"
          horizontalPadding: Commons.Style.spacing.sm
          verticalPadding: Commons.Style.spacing.xxs
          onClicked: root.pushWindowOpacity(root.previewActive - Model.STEP, root.previewInactive)
        }

        PanelSlider {
          id: activeSlider
          Layout.fillWidth: true
          bar: root.bar
          minimum: Model.MIN_OPACITY
          maximum: Model.MAX_OPACITY
          step: Model.STEP
          value: root.previewActive
          fillColor: Commons.Color.accent
          knobColor: Commons.Color.popups.text
          onMoved: function(val) {
            root.pushWindowOpacity(val, root.previewInactive)
          }
          onReleased: function(val) {
            root.pushWindowOpacity(val, root.previewInactive)
          }
        }

        Button {
          text: "+"
          horizontalPadding: Commons.Style.spacing.sm
          verticalPadding: Commons.Style.spacing.xxs
          onClicked: root.pushWindowOpacity(root.previewActive + Model.STEP, root.previewInactive)
        }

        Text {
          textFormat: Text.PlainText
          text: root.pctText(activeSlider.liveValue)
          color: Commons.Color.popups.text
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.bodySmall
          horizontalAlignment: Text.AlignRight
          Layout.preferredWidth: Commons.Style.space(38)
        }
      }

      // Inactive row
      RowLayout {
        width: parent.width
        spacing: Commons.Style.spacing.sm

        Text {
          textFormat: Text.PlainText
          text: root.t("panel.inactiveOpacity")
          color: Commons.Color.popups.text
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.bodySmall
          Layout.preferredWidth: Commons.Style.space(56)
        }

        Button {
          text: "-"
          horizontalPadding: Commons.Style.spacing.sm
          verticalPadding: Commons.Style.spacing.xxs
          onClicked: root.pushWindowOpacity(root.previewActive, root.previewInactive - Model.STEP)
        }

        PanelSlider {
          id: inactiveSlider
          Layout.fillWidth: true
          bar: root.bar
          minimum: Model.MIN_OPACITY
          maximum: Model.MAX_OPACITY
          step: Model.STEP
          value: root.previewInactive
          fillColor: Commons.Color.accent
          knobColor: Commons.Color.popups.text
          onMoved: function(val) {
            root.pushWindowOpacity(root.previewActive, val)
          }
          onReleased: function(val) {
            root.pushWindowOpacity(root.previewActive, val)
          }
        }

        Button {
          text: "+"
          horizontalPadding: Commons.Style.spacing.sm
          verticalPadding: Commons.Style.spacing.xxs
          onClicked: root.pushWindowOpacity(root.previewActive, root.previewInactive + Model.STEP)
        }

        Text {
          textFormat: Text.PlainText
          text: root.pctText(inactiveSlider.liveValue)
          color: Commons.Color.popups.text
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.bodySmall
          horizontalAlignment: Text.AlignRight
          Layout.preferredWidth: Commons.Style.space(38)
        }
      }
    }

    // 3. Quick Presets
    Column {
      width: parent.width
      spacing: Commons.Style.spacing.xs
      opacity: root.widget && root.widget.hasFocusedWindow ? 1.0 : 0.45
      enabled: root.widget ? root.widget.hasFocusedWindow : false

      Text {
        textFormat: Text.PlainText
        text: root.t("panel.presets.title")
        color: Commons.Color.muted
        font.family: Commons.Style.font.family
        font.pixelSize: Commons.Style.font.caption
      }

      GridLayout {
        width: parent.width
        columns: 2
        columnSpacing: Commons.Style.spacing.sm
        rowSpacing: Commons.Style.spacing.sm

        Button {
          Layout.fillWidth: true
          bordered: true
          text: root.t("panel.presets.solid")
          fontSize: Commons.Style.font.bodySmall
          onClicked: {
            if (!root.widget) return
            root.previewActive = 1.0
            root.previewInactive = 1.0
            root.widget.runCli(["set", "1.00", "1.00", "--json"], true, "set")
          }
        }

        Button {
          Layout.fillWidth: true
          bordered: true
          text: root.t("panel.presets.glassy")
          fontSize: Commons.Style.font.bodySmall
          onClicked: {
            if (!root.widget) return
            root.previewActive = 0.80
            root.previewInactive = 0.72
            root.widget.runCli(["set", "0.80", "0.72", "--json"], true, "set")
          }
        }

        Button {
          Layout.fillWidth: true
          bordered: true
          text: root.t("panel.presets.transparent")
          fontSize: Commons.Style.font.bodySmall
          onClicked: {
            if (!root.widget) return
            root.previewActive = 0.65
            root.previewInactive = 0.55
            root.widget.runCli(["set", "0.65", "0.55", "--json"], true, "set")
          }
        }

        Button {
          Layout.fillWidth: true
          bordered: true
          text: root.t("panel.presets.reset")
          fontSize: Commons.Style.font.bodySmall
          onClicked: {
            if (!root.widget) return
            root.widget.runCli(["reset", "--json"], true, "reset")
          }
        }
      }
    }

    PanelSeparator {
      foreground: Commons.Color.popups.text
    }

    // 4. Per-App Rules
    Column {
      width: parent.width
      spacing: Commons.Style.spacing.xs

      RowLayout {
        width: parent.width
        spacing: Commons.Style.spacing.sm

        Text {
          textFormat: Text.PlainText
          text: root.t("panel.rules.title")
          color: Commons.Color.popups.text
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.bodySmall
          font.bold: true
        }

        Text {
          textFormat: Text.PlainText
          Layout.fillWidth: true
          text: {
            var count = root.widget && root.widget.rules ? root.widget.rules.length : 0
            return root.tn("panel.rules.count", count).arg(Commons.I18n.formatNumber(count, 0))
          }
          color: Commons.Color.muted
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
        }

        Button {
          bordered: true
          text: root.t("panel.rules.addFocused")
          fontSize: Commons.Style.font.caption
          horizontalPadding: Commons.Style.spacing.sm
          verticalPadding: Commons.Style.spacing.xxs
          enabled: root.widget && root.widget.hasFocusedWindow && root.widget.focusedClass !== ""
          opacity: enabled ? 1.0 : 0.45
          onClicked: {
            if (!root.widget || !root.widget.hasFocusedWindow || !root.widget.focusedClass) return
            root.widget.runCli([
              "rule-add",
              "--class", root.widget.focusedClass,
              "--active", root.previewActive.toFixed(2),
              "--inactive", root.previewInactive.toFixed(2),
              "--json"
            ], true, "rule-add")
          }
        }
      }

      Text {
        visible: !root.widget || !root.widget.rules || root.widget.rules.length === 0
        textFormat: Text.PlainText
        text: root.t("panel.rules.empty")
        color: Commons.Color.muted
        font.family: Commons.Style.font.family
        font.pixelSize: Commons.Style.font.bodySmall
        width: parent.width
      }

      ListView {
        id: rulesList
        visible: root.widget && root.widget.rules && root.widget.rules.length > 0
        width: parent.width
        height: Math.min(contentHeight, Commons.Style.space(120))
        clip: true
        spacing: Commons.Style.spacing.xs
        model: root.widget ? root.widget.rules : []

        delegate: BorderSurface {
          required property var modelData
          width: rulesList.width
          height: ruleRow.implicitHeight + Commons.Style.spacing.xs * 2
          radius: Commons.Style.cornerRadius
          color: Commons.Style.normalFillFor(Commons.Color.popups.text, Commons.Color.accent)
          borderSpec: Commons.Border.none()

          RowLayout {
            id: ruleRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Commons.Style.spacing.sm
            anchors.rightMargin: Commons.Style.spacing.xs
            spacing: Commons.Style.spacing.sm

            Column {
              Layout.fillWidth: true
              spacing: Commons.Style.space(1)

              Text {
                textFormat: Text.PlainText
                width: parent.width
                elide: Text.ElideRight
                text: Model.sanitizePlainText(modelData.class || "", 36)
                color: Commons.Color.popups.text
                font.family: Commons.Style.font.family
                font.pixelSize: Commons.Style.font.bodySmall
              }

              Text {
                visible: String(modelData.title || "") !== ""
                textFormat: Text.PlainText
                width: parent.width
                elide: Text.ElideRight
                text: Model.sanitizePlainText(modelData.title || "", 44)
                color: Commons.Color.muted
                font.family: Commons.Style.font.family
                font.pixelSize: Commons.Style.font.caption
              }
            }

            Text {
              textFormat: Text.PlainText
              text: root.t("panel.rules.values")
                .arg(Commons.I18n.formatNumber(Model.toPercent(modelData.active), 0))
                .arg(Commons.I18n.formatNumber(Model.toPercent(modelData.inactive), 0))
              color: Commons.Color.muted
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.caption
            }

            Button {
              iconText: "\u{F0156}"
              tooltipText: root.t("panel.rules.delete")
              horizontalPadding: Commons.Style.spacing.xs
              verticalPadding: Commons.Style.spacing.xxs
              onClicked: {
                if (!root.widget) return
                var args = ["rule-remove", "--class", String(modelData.class || "")]
                if (String(modelData.title || "") !== "") {
                  args.push("--title", String(modelData.title))
                }
                args.push("--json")
                root.widget.runCli(args, true, "rule-remove")
              }
            }
          }
        }
      }
    }

    // 5. Collapsible Global Defaults & Theme Sync
    Column {
      width: parent.width
      visible: root.settingsExpanded
      spacing: Commons.Style.spacing.sm

      PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      Text {
        textFormat: Text.PlainText
        text: root.t("panel.global.title")
        color: Commons.Color.popups.text
        font.family: Commons.Style.font.family
        font.pixelSize: Commons.Style.font.bodySmall
        font.bold: true
      }

      RowLayout {
        width: parent.width
        spacing: Commons.Style.spacing.sm

        Column {
          Layout.fillWidth: true
          spacing: Commons.Style.space(1)
          Text {
            textFormat: Text.PlainText
            text: root.t("panel.global.themeSync")
            color: Commons.Color.popups.text
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.bodySmall
          }
          Text {
            textFormat: Text.PlainText
            text: root.t("panel.global.themeSyncDesc")
            color: Commons.Color.muted
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption
            wrapMode: Text.WordWrap
            width: parent.width
          }
        }

        ToggleSwitch {
          checked: root.widget ? root.widget.themeSync : true
          foreground: Commons.Color.popups.text
          accent: Commons.Color.accent
          onToggled: {
            if (!root.widget) return
            var next = !root.widget.themeSync
            root.widget.runCli(["theme-sync", next ? "true" : "false", "--json"], true, "theme-sync")
          }
        }
      }

      RowLayout {
        width: parent.width
        spacing: Commons.Style.spacing.sm

        Column {
          Layout.fillWidth: true
          spacing: Commons.Style.space(1)
          Text {
            textFormat: Text.PlainText
            text: root.t("panel.global.enabled")
            color: Commons.Color.popups.text
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.bodySmall
          }
          Text {
            textFormat: Text.PlainText
            text: root.t("panel.global.enabledDesc")
            color: Commons.Color.muted
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption
            wrapMode: Text.WordWrap
            width: parent.width
          }
        }

        ToggleSwitch {
          checked: root.widget && root.widget.globalDefaults ? root.widget.globalDefaults.enabled : false
          foreground: Commons.Color.popups.text
          accent: Commons.Color.accent
          onToggled: {
            if (!root.widget) return
            var next = !(root.widget.globalDefaults && root.widget.globalDefaults.enabled)
            root.widget.runCli([
              "global-set",
              "--enabled", next ? "true" : "false",
              "--active", root.draftGlobalActive.toFixed(2),
              "--inactive", root.draftGlobalInactive.toFixed(2),
              "--apply-existing", "true",
              "--json"
            ], true, "global-set")
          }
        }
      }

      RowLayout {
        width: parent.width
        spacing: Commons.Style.spacing.sm

        Text {
          textFormat: Text.PlainText
          text: root.t("panel.activeOpacity")
          color: Commons.Color.popups.text
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
          Layout.preferredWidth: Commons.Style.space(52)
        }

        PanelSlider {
          id: globalActiveSlider
          Layout.fillWidth: true
          bar: root.bar
          minimum: Model.MIN_OPACITY
          maximum: Model.MAX_OPACITY
          step: Model.STEP
          value: root.draftGlobalActive
          fillColor: Commons.Color.accent
          knobColor: Commons.Color.popups.text
          onMoved: function(val) { root.draftGlobalActive = Model.clampOpacity(val) }
          onReleased: function(val) { root.draftGlobalActive = Model.clampOpacity(val) }
        }

        Text {
          textFormat: Text.PlainText
          text: root.pctText(globalActiveSlider.liveValue)
          color: Commons.Color.muted
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
          horizontalAlignment: Text.AlignRight
          Layout.preferredWidth: Commons.Style.space(36)
        }
      }

      RowLayout {
        width: parent.width
        spacing: Commons.Style.spacing.sm

        Text {
          textFormat: Text.PlainText
          text: root.t("panel.inactiveOpacity")
          color: Commons.Color.popups.text
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
          Layout.preferredWidth: Commons.Style.space(52)
        }

        PanelSlider {
          id: globalInactiveSlider
          Layout.fillWidth: true
          bar: root.bar
          minimum: Model.MIN_OPACITY
          maximum: Model.MAX_OPACITY
          step: Model.STEP
          value: root.draftGlobalInactive
          fillColor: Commons.Color.accent
          knobColor: Commons.Color.popups.text
          onMoved: function(val) { root.draftGlobalInactive = Model.clampOpacity(val) }
          onReleased: function(val) { root.draftGlobalInactive = Model.clampOpacity(val) }
        }

        Text {
          textFormat: Text.PlainText
          text: root.pctText(globalInactiveSlider.liveValue)
          color: Commons.Color.muted
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
          horizontalAlignment: Text.AlignRight
          Layout.preferredWidth: Commons.Style.space(36)
        }
      }

      Button {
        width: parent.width
        bordered: true
        text: root.t("panel.global.applyAll")
        fontSize: Commons.Style.font.bodySmall
        onClicked: {
          if (!root.widget) return
          var en = root.widget.globalDefaults ? root.widget.globalDefaults.enabled : false
          root.widget.runCli([
            "global-set",
            "--enabled", en ? "true" : "false",
            "--active", root.draftGlobalActive.toFixed(2),
            "--inactive", root.draftGlobalInactive.toFixed(2),
            "--apply-existing", "true",
            "--json"
          ], true, "global-set")
        }
      }
    }

    // 6. Subtle Status Line
    Text {
      visible: root.widget && root.widget.statusMessage !== ""
      textFormat: Text.PlainText
      width: parent.width
      elide: Text.ElideRight
      text: root.widget ? root.widget.statusMessage : ""
      color: root.widget && root.widget.statusIsError ? Commons.Color.urgent : Commons.Color.muted
      font.family: Commons.Style.font.family
      font.pixelSize: Commons.Style.font.caption
    }
  }
}
