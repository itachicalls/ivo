class_name Pages
extends RefCounted
## The bedtime story Aster never finished, pressed one page to a region, and the names
## of the seven regions as they are written on the mural.

const ORDER: Array[String] = ["orchard", "aviary", "ink", "ribs", "salt", "nursery", "canopy"]

const PLACE := {
	"orchard": "The Glass Orchard",
	"aviary": "The Drowned Aviary",
	"ink": "The Ink Meridian",
	"ribs": "The City Under the Ribs",
	"salt": "The Salt Theater",
	"nursery": "The Nursery of Unfinished Things",
	"canopy": "The Blind Canopy",
}

const NUMERAL := {
	"orchard": "I", "aviary": "II", "ink": "III", "ribs": "IV", "salt": "V", "nursery": "VI", "canopy": "VII",
}

## Which region a room belongs to. The hall belongs to none: it is home.
const REGION := {
	"descent": "orchard", "glade": "orchard", "tombs": "orchard", "bridge": "orchard", "pear": "orchard",
	"weir": "aviary", "nave": "aviary", "loft": "aviary", "choir": "aviary",
	"ink": "ink", "ribs": "ribs", "salt": "salt", "nursery": "nursery", "canopy": "canopy",
}

const LINES := {
	"orchard": ["Once there was a field, and the field had a girl in it.", "She would not come in when the lamps were lit."],
	"aviary": ["The birds knew what to call her, and would not say it.", "Birds are polite about what they love."],
	"ink": ["I wrote the day down so it could not leave.", "The ink would not dry."],
	"ribs": ["If I do not breathe out, it is still that evening."],
	"salt": ["I practiced goodbye on a chair.", "The chair was better at it."],
	"nursery": ["I drew her smaller. I drew her quieter.", "None of them would come in either."],
	"canopy": ["Sister, if you are reading this, you held the lamp longer than I asked.", "Let it be said. I am ready to hear it wrong."],
}

const WHOLE := "Seven pages. A bedtime story, left unfinished so the night could not end."

static func found(id: String) -> bool:
	return bool(Game.flags.get("page_" + id, false))

static func count() -> int:
	var n := 0
	for id in ORDER:
		if found(id):
			n += 1
	return n

static func lines(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line: String in LINES.get(id, []):
		out.append("#" + line)
	return out

## The verbs the cloak has learned, in the order the book gives them.
static func verbs() -> PackedStringArray:
	var out := PackedStringArray()
	var flags: Dictionary = Game.flags
	if Game.moth_burst:
		out.append("Moth Burst")
	if bool(flags.get("pendulum", false)):
		out.append("Pendulum")
	if bool(flags.get("sentence", false)):
		out.append("Sentence")
	if bool(flags.get("quiet", false)):
		out.append("Quiet Step")
	if bool(flags.get("parry", false)):
		out.append("Glass Parry")
	if bool(flags.get("lend", false)):
		out.append("Lend")
	return out

## What the pause shows when the pages are asked for.
static func journal() -> String:
	var out := PackedStringArray()
	out.append("The pages")
	out.append("")
	for id in ORDER:
		if found(id):
			out.append(" ".join(PackedStringArray(LINES[id])))
		else:
			out.append("·   ·   ·")
	if count() >= ORDER.size():
		out.append("")
		out.append(WHOLE)
	out.append("")
	var known := verbs()
	out.append("Verbs:  %s" % ("  ·  ".join(known) if not known.is_empty() else "none yet"))
	out.append("Syllables at the loom:  %d        Kept:  %d        Felled:  %d" % [Game.syllables, Game.calmed, Game.shattered])
	return "\n".join(out)
