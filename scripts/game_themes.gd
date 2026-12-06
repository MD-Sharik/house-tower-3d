class_name GameThemes
extends RefCounted
## Visual world themes controlling house block palettes, roof trims, sky, and hill colors.

const THEMES: Array[Dictionary] = [
	{
		"id": "sunny",
		"name": "Sunny Meadow",
		"subtitle": "Cozy clay houses & bright sky",
		"roof": Color(0.93, 0.77, 0.56),
		"sky_top": Color(0.04, 0.54, 0.98),
		"sky_horizon": Color(0.50, 0.88, 1.0),
		"hill_main": Color(0.56, 0.83, 0.24),
		"hill_back": Color(0.47, 0.76, 0.22),
		"leaf": Color(0.28, 0.68, 0.18),
		"palette": [
			Color(0.93, 0.45, 0.42), # Warm Coral Salmon (Base)
			Color(0.97, 0.59, 0.16), # Soft Tangerine
			Color(0.08, 0.70, 0.30), # Cozy Toy Green
			Color(0.89, 0.16, 0.22), # Rich Cherry Red
			Color(0.32, 0.66, 0.92), # Soft Sky Blue
			Color(0.96, 0.75, 0.20), # Warm Marigold
			Color(0.92, 0.36, 0.16), # Terracotta Orange
			Color(0.54, 0.36, 0.86), # Soft Toy Violet
		],
	},
	{
		"id": "candy",
		"name": "Candy Pastel",
		"subtitle": "Soft macaron colors & dreamy sky",
		"roof": Color(0.98, 0.92, 0.85),
		"sky_top": Color(0.52, 0.72, 0.98),
		"sky_horizon": Color(0.98, 0.82, 0.90),
		"hill_main": Color(0.62, 0.87, 0.66),
		"hill_back": Color(0.52, 0.78, 0.60),
		"leaf": Color(0.44, 0.76, 0.54),
		"palette": [
			Color(0.98, 0.52, 0.66),
			Color(0.52, 0.88, 0.78),
			Color(0.99, 0.82, 0.46),
			Color(0.72, 0.60, 0.96),
			Color(0.54, 0.80, 0.98),
			Color(0.98, 0.65, 0.52),
		],
	},
	{
		"id": "sunset",
		"name": "Sunset Villa",
		"subtitle": "Warm Mediterranean golden hour",
		"roof": Color(0.94, 0.76, 0.54),
		"sky_top": Color(0.32, 0.24, 0.56),
		"sky_horizon": Color(0.99, 0.60, 0.40),
		"hill_main": Color(0.56, 0.64, 0.22),
		"hill_back": Color(0.44, 0.52, 0.18),
		"leaf": Color(0.36, 0.50, 0.15),
		"palette": [
			Color(0.90, 0.36, 0.24),
			Color(0.96, 0.64, 0.18),
			Color(0.84, 0.26, 0.44),
			Color(0.48, 0.28, 0.58),
			Color(0.22, 0.56, 0.60),
			Color(0.94, 0.48, 0.28),
		],
	},
	{
		"id": "night",
		"name": "Twilight Neon",
		"subtitle": "Crisp twilight sky & glowing tones",
		"roof": Color(0.76, 0.82, 0.92),
		"sky_top": Color(0.06, 0.09, 0.26),
		"sky_horizon": Color(0.20, 0.34, 0.62),
		"hill_main": Color(0.16, 0.48, 0.44),
		"hill_back": Color(0.11, 0.36, 0.36),
		"leaf": Color(0.12, 0.54, 0.46),
		"palette": [
			Color(0.10, 0.80, 0.92),
			Color(0.94, 0.24, 0.62),
			Color(0.54, 0.34, 0.96),
			Color(0.20, 0.86, 0.52),
			Color(0.98, 0.72, 0.18),
			Color(0.26, 0.56, 0.98),
		],
	},
]


static func get_theme(index: int) -> Dictionary:
	return THEMES[clampi(index, 0, THEMES.size() - 1)]
