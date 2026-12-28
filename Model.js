.pragma library

var MIN_OPACITY = 0.10
var MAX_OPACITY = 1.00
var STEP = 0.05
var MAX_JSON_BYTES = 131072

function clampOpacity(value) {
  var n = Number(value)
  if (!isFinite(n)) return MAX_OPACITY
  var clamped = Math.max(MIN_OPACITY, Math.min(MAX_OPACITY, n))
  return Math.round(clamped * 100) / 100
}

function toPercent(value) {
  return Math.round(clampOpacity(value) * 100)
}

function normalizeAddress(addr) {
  var s = String(addr || "").replace(/^\s+|\s+$/g, "").toLowerCase()
  if (!s) return ""
  if (s.indexOf("address:") === 0) s = s.substring(8)
  if (s.indexOf("0x") !== 0) s = "0x" + s
  if (!/^0x[0-9a-f]+$/.test(s)) return ""
  return s
}

function sanitizePlainText(text, maxLen) {
  var limit = (typeof maxLen === "number" && maxLen > 0) ? Math.floor(maxLen) : 80
  var s = String(text === undefined || text === null ? "" : text)
  // Strip ASCII control characters (except space) and collapse whitespace/newlines
  s = s.replace(/[\u0000-\u001F\u007F]/g, " ")
  s = s.replace(/\s+/g, " ").replace(/^\s+|\s+$/g, "")
  // Neutralize markup delimiters so AutoText sinks (e.g. shared tooltips) cannot parse tags/entities
  s = s.replace(/&/g, "\uFF06").replace(/</g, "\u2039").replace(/>/g, "\u203A")
  if (s.length > limit) {
    s = s.substring(0, Math.max(1, limit - 1)) + "\u2026"
  }
  return s
}

function matchRule(rules, winClass, winTitle) {
  if (!Array.isArray(rules) || !winClass) return null
  var cls = String(winClass)
  var title = String(winTitle || "")
  var classOnlyMatch = null
  for (var i = 0; i < rules.length; i++) {
    var r = rules[i]
    if (!r || String(r.class || "") !== cls) continue
    var rTitle = String(r.title || "")
    if (rTitle !== "" && rTitle === title) {
      return {
        class: cls,
        title: rTitle,
        active: clampOpacity(r.active),
        inactive: clampOpacity(r.inactive)
      }
    }
    if (rTitle === "" && !classOnlyMatch) {
      classOnlyMatch = {
        class: cls,
        title: "",
        active: clampOpacity(r.active),
        inactive: clampOpacity(r.inactive)
      }
    }
  }
  return classOnlyMatch
}

function defaultGlobalDefaults() {
  return {
    enabled: false,
    active: 0.90,
    inactive: 0.78,
    applyToExisting: true
  }
}

function parseStatusJson(raw) {
  var fallback = {
    ok: false,
    error: "Invalid CLI response",
    window: null,
    active: 1.00,
    inactive: 1.00,
    source: "theme",
    themeSync: true,
    globalDefaults: defaultGlobalDefaults(),
    rules: [],
    omarchyMode: "transparent"
  }
  var s = String(raw || "")
  if (!s || s.length > MAX_JSON_BYTES) return fallback
  try {
    var parsed = JSON.parse(s)
    if (!parsed || typeof parsed !== "object") return fallback
    var gd = parsed.globalDefaults && typeof parsed.globalDefaults === "object"
      ? {
          enabled: !!parsed.globalDefaults.enabled,
          active: clampOpacity(parsed.globalDefaults.active !== undefined ? parsed.globalDefaults.active : 0.90),
          inactive: clampOpacity(parsed.globalDefaults.inactive !== undefined ? parsed.globalDefaults.inactive : 0.78),
          applyToExisting: parsed.globalDefaults.applyToExisting !== false
        }
      : defaultGlobalDefaults()
    var win = null
    if (parsed.window && typeof parsed.window === "object" && parsed.window.address) {
      win = {
        address: normalizeAddress(parsed.window.address),
        class: String(parsed.window.class || ""),
        title: String(parsed.window.title || "")
      }
    }
    var rules = []
    if (Array.isArray(parsed.rules)) {
      var cap = Math.min(parsed.rules.length, 200)
      for (var i = 0; i < cap; i++) {
        var r = parsed.rules[i]
        if (!r || typeof r !== "object" || !r.class) continue
        rules.push({
          class: String(r.class),
          title: String(r.title || ""),
          active: clampOpacity(r.active),
          inactive: clampOpacity(r.inactive)
        })
      }
    }
    var src = String(parsed.source || "theme")
    if (src !== "session" && src !== "rule" && src !== "global" && src !== "theme") src = "theme"
    return {
      ok: !!parsed.ok,
      error: String(parsed.error || ""),
      window: win,
      active: clampOpacity(parsed.active !== undefined ? parsed.active : 1.00),
      inactive: clampOpacity(parsed.inactive !== undefined ? parsed.inactive : 1.00),
      source: src,
      themeSync: parsed.themeSync !== false,
      globalDefaults: gd,
      rules: rules,
      omarchyMode: String(parsed.omarchyMode || "transparent")
    }
  } catch (e) {
    return fallback
  }
}
