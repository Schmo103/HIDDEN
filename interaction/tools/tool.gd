class_name Tool
extends RefCounted
## The kinds of tool that jobs ask for. An item can be several at once, such as a toolbox.

enum Kind { BARE_HANDS, SCREWDRIVER, CROWBAR, HAMMER, WRENCH, AXE, SAW, KNIFE }

const NAMES: Dictionary[Kind, String] = {
	Kind.BARE_HANDS: "bare hands",
	Kind.SCREWDRIVER: "a screwdriver",
	Kind.CROWBAR: "a crowbar",
	Kind.HAMMER: "a hammer",
	Kind.WRENCH: "a wrench",
	Kind.AXE: "an axe",
	Kind.SAW: "a saw",
	Kind.KNIFE: "a knife",
}


## Joins names of tools for a sentence: "a screwdriver, a wrench or a crowbar".
static func list(kinds: Array[Kind], last_word := "or") -> String:
	var names := kinds.map(func(kind: Kind) -> String: return NAMES[kind])
	if names.size() < 2:
		return "".join(names)
	var last: String = names.pop_back()
	return "%s %s %s" % [", ".join(names), last_word, last]
