extends RefCounted
## Each mission has a link of its own, for somebody who never played: it opens right in the mission, with no menu.
## The pages behind these addresses, with their picture and their words, are landing/i18n/*.json › missions.

const SITE := "https://battleforlaroma.com/"
## What the address asks for (?mision=) -> the map it is played on, and its page in each language.
const ALL := {
	"ajolote": {"event": "axolotl", "map": "romita", "es": "ajolote/", "en": "en/axolotl/",
		"share": "A giant axolotl is painting La Roma purple, and I was there:"},
	"emos": {"event": "emos_punks", "map": "insurgentes", "es": "emos-contra-punks/", "en": "en/emos-vs-punks/",
		"share": "Emos against punks at the Insurgentes roundabout, and I sold them water:"}}

## The mission this page was opened for, or "". From the source: -- --mision=emos
static func asked() -> String:
	var said := ""
	if OS.has_feature("web"):
		said = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('mision') || ''", true))
	elif OS.is_debug_build():
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--mision="):
				said = argument.trim_prefix("--mision=")
	return said if ALL.has(said) else ""

## Which mission a match is, or "".
static func of(game: RefCounted) -> String:
	if game != null and game.moment:
		for key: String in ALL:
			if ALL[key].map == game.map_id:
				return key
	return ""

static func address(key: String) -> String:
	return SITE + str(ALL[key]["es" if TranslationServer.get_locale().begins_with("es") else "en"])
