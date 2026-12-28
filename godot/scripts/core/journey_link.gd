## A journey carried to another device: the save, squeezed small and written behind the # of the game's own address.
## What stands behind the # stays in the browser, no server ever sees it. Nothing to log into, nothing kept about anybody.
class_name JourneyLink

const MARK := "#journey="
const HOME := "https://roveraxel.github.io/Biertan/"
const MOST := 200000   # bytes: a real journey is about three thousand

static var brought: Dictionary = {}   # came in with the address, waits on the title until it is opened

static func pack(d: Dictionary) -> String:
	var b := JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	return Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").replace("=", "")

## The journey in a link (or in the bare code); empty if there is none or it is damaged.
static func unpack(link: String) -> Dictionary:
	var code := link.strip_edges()
	if code.contains(MARK): code = code.get_slice(MARK, 1)
	code = code.replace("-", "+").replace("_", "/")
	if code.length() < 40 or code.length() > MOST: return {}
	for c in code:
		if not (c == "+" or c == "/" or (c >= "0" and c <= "9") or (c >= "A" and c <= "Z") or (c >= "a" and c <= "z")): return {}
	while code.length() % 4 != 0: code += "="
	var raw := Marshalls.base64_to_raw(code)
	if raw.size() < 18 or raw[0] != 0x1f or raw[1] != 0x8b: return {}
	var plain := raw.decompress_dynamic(MOST, FileAccess.COMPRESSION_GZIP)
	if plain.is_empty(): return {}
	var json := JSON.new()
	if json.parse(plain.get_string_from_utf8()) != OK: return {}
	return _clean(json.data)

## It came from outside: only what a journey may hold, in the shape it may have.
static func _clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary or int(_number(raw.get("v"), 0.0)) != 2: return {}
	var d := {}
	for k: Variant in raw:
		var v: Variant = raw[k]
		if not k is String or k.length() > 24: continue
		if k == "side":
			if not v is Array: return {}
			var known: Array[String] = []
			for f: Variant in v:
				if f is String and f.length() < 64 and known.size() < 2000: known.append(f)
			d[k] = known
		elif k == "at":
			if v is Array and v.size() == 2 and (v[0] is float) and (v[1] is float) and is_finite(v[0]) and is_finite(v[1]): d[k] = [v[0], v[1]]
		elif k == "road":
			d[k] = v if v is String and G.NAMES.has(v) else ""
		elif k == "when": d[k] = str(v).left(16)
		elif v is bool: d[k] = v
		elif v is float and is_finite(v): d[k] = clampf(v, -1.0e6, 1.0e7)
	return d

static func _number(v: Variant, otherwise: float) -> float: return v if v is float else otherwise

static func link(d: Dictionary) -> String:
	var here: Variant = JavaScriptBridge.eval("location.origin + location.pathname") if OS.has_feature("web") else HOME
	return str(here) + MARK + pack(d)

## At the start of the game: is there a journey in the address? It is taken out of the address at once,
## so that loading the page again does not offer it twice.
static func look() -> void:
	if not OS.has_feature("web"): return
	var hash: Variant = JavaScriptBridge.eval("location.hash")
	if not hash is String or not hash.begins_with(MARK): return
	brought = unpack(hash)
	JavaScriptBridge.eval("history.replaceState(null, '', location.pathname + location.search)")

## On a phone the usual share sheet, elsewhere the clipboard; if the browser allows neither, a line to copy by hand.
static func hand_over(d: Dictionary) -> void:
	var l := link(d)
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(l)
		return
	JavaScriptBridge.eval("""(function (l) {
		var byHand = function () { window.prompt('Copy this link and open it on the other device:', l); };
		var oldWay = function () {
			var t = document.createElement('textarea'), was = document.activeElement, ok = false;
			t.value = l; t.style.position = 'fixed'; t.style.opacity = 0; document.body.appendChild(t); t.select();
			try { ok = document.execCommand('copy'); } catch (e) {}
			t.remove(); if (was && was.focus) was.focus();
			if (!ok) byHand();
		};
		var copy = function () { if (navigator.clipboard) navigator.clipboard.writeText(l).catch(oldWay); else oldWay(); };
		if (navigator.share && navigator.maxTouchPoints > 1 && matchMedia('(pointer: coarse)').matches)
			navigator.share({ title: 'Biertan', url: l }).catch(function (e) { if (e.name !== 'AbortError') copy(); });
		else copy();
	})(%s)""" % JSON.stringify(l))
