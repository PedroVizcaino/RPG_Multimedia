class_name ElementTypes
extends RefCounted

enum Type {
	FUEGO,
	AGUA,
	PLANTA,
	ELECTRICO,
}

const TYPE_NAMES: Dictionary = {
	Type.FUEGO: "Fuego",
	Type.AGUA: "Agua",
	Type.PLANTA: "Planta",
	Type.ELECTRICO: "Eléctrico",
}

const EFFECTIVENESS_MATRIX: Dictionary = {
	Type.FUEGO: {
		Type.PLANTA: 2.0,
		Type.AGUA: 0.5,
	},
	Type.PLANTA: {
		Type.AGUA: 2.0,
		Type.FUEGO: 0.5,
		Type.ELECTRICO: 0.5,
	},
	Type.AGUA: {
		Type.FUEGO: 2.0,
		Type.PLANTA: 0.5,
		Type.ELECTRICO: 0.5,
	},
	Type.ELECTRICO: {
		Type.AGUA: 2.0,
	},
}


static func get_multiplier(attacker: Type, defender: Type) -> float:
	if EFFECTIVENESS_MATRIX.has(attacker):
		var matchups: Dictionary = EFFECTIVENESS_MATRIX[attacker] as Dictionary
		if matchups.has(defender):
			return matchups[defender] as float
	return 1.0


static func get_type_name(element_type: Type) -> String:
	return TYPE_NAMES.get(element_type, "Desconocido") as String


static func get_effectiveness_text(multiplier: float) -> String:
	if multiplier > 1.0:
		return "¡Es muy eficaz!"
	if multiplier < 1.0:
		return "No es muy eficaz..."
	return ""
