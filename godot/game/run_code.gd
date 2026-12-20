## A History run (or several) as a short code testers can paste into a
## message (the user, 2026-11-29: the plain JSON was too big to send). The
## run made compact (numbers as whole numbers, a turn's elements as
## "C1H2O1"), as JSON, gzipped, base64, after "ELM1:". Unpacked again by
## tools/run_code.py.
class_name RunCode

const PREFIX := "ELM1:"


static func encode(runs: Array) -> String:
	var small := runs.map(_compact)
	var raw := JSON.stringify(small).to_utf8_buffer()
	return PREFIX + Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_GZIP))


## Floats with nothing after the point as ints, all the way down; a visit's
## elements as one string.
static func _compact(v: Variant) -> Variant:
	if v is float and v == floorf(v) and absf(v) < 1e15:
		return int(v)
	if v is Array:
		return v.map(_compact)
	if v is Dictionary:
		var out := {}
		for k in v:
			if k == "elements" and v[k] is Dictionary:
				var e := ""
				for sym in v[k]:
					e += "%s%d" % [sym, int(v[k][sym])]
				out[k] = e
			else:
				out[k] = _compact(v[k])
		return out
	return v


## Shares the code: on the web the phone's share menu (Messages, mail...),
## falling back to the clipboard; elsewhere (and a desktop browser: the user, 2026-12-20, it's
## the Windows share window there) the clipboard. Returns true if
## it went to the clipboard (the caller says "Copied!").
static func share(code: String) -> bool:
	if OS.has_feature("web"):
		var js := "(function(t){if(navigator.share&&matchMedia('(pointer: coarse)').matches){navigator.share({text:t}).catch(function(){});return 1}return 0})(%s)" % JSON.stringify(code)
		if JavaScriptBridge.eval(js, true) == 1:
			return false
	DisplayServer.clipboard_set(code)
	return true
