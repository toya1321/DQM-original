extends RefCounted
## Independent validation only. Not connected to legacy saves or gameplay.
## C80-07, C81-03, C83-02, D84-06; APP-20261228-R84-ALL.
## live_widths is an explicit, branch-scoped projection of ALL live individuals.
## Widths must already be resolved from approved permanent body data.
## HP does not affect occupancy. This validator does not validate body provenance.

const FIELD_WIDTH := 4
const STORAGE_COUNT := 5000


static func validate(formation: Dictionary, live_widths: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var uuid := RegEx.new()
	# Canonical lowercase only; reject alternate spellings rather than alias IDs.
	uuid.compile("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
	if not _is_uuid(formation.get("branchId"), uuid):
		errors.append("branchId: explicit UUID required")
	var revision: Variant = formation.get("revision")
	# Godot int is signed 64 bit: larger uint64 revisions need another codec.
	if not revision is int or revision < 0:
		errors.append("revision: nonnegative Godot integer required; no coercion")
	for id: Variant in live_widths:
		if not _is_uuid(id, uuid):
			errors.append("live_widths: invalid UUID")
		var width: Variant = live_widths[id]
		if not width is int or width < 1 or width > FIELD_WIDTH:
			errors.append("live_widths: permanent width must be explicitly 1..4")
	var seen := {}
	for location: String in ["front", "reserve", "storage"]:
		var members: Variant = formation.get(location)
		if not members is Array:
			errors.append(location + ": explicit array required")
			continue
		var width_sum := 0
		if location == "storage" and members.size() > STORAGE_COUNT:
			errors.append("storage: exceeds 5000 individuals")
		for id: Variant in members:
			if not _is_uuid(id, uuid):
				errors.append(location + ": invalid UUID")
				continue
			if seen.has(id):
				errors.append(location + ": duplicate ownership " + id)
			seen[id] = true
			if not live_widths.has(id):
				errors.append(location + ": unknown live individual " + id)
				continue
			var width: Variant = live_widths[id]
			if width is int and width >= 1 and width <= FIELD_WIDTH:
				width_sum += width
		if location != "storage" and width_sum > FIELD_WIDTH:
			errors.append(location + ": exceeds permanent width 4")
	for id: Variant in live_widths:
		if not seen.has(id):
			errors.append("unassigned live individual")
	return errors


static func _is_uuid(value: Variant, pattern: RegEx) -> bool:
	return value is String and pattern.search(value) != null
