extends RefCounted

const REGIONS := [
	"Verdant Valley",
	"Stonefort",
	"Whisperwood",
	"Mirrorlake",
	"Ancient Kingdom",
	"Skyreach Highlands",
	"Frostcrown Peaks",
	"Azure Coast"
]
const ISLANDS := [Vector2(-265, 319), Vector2(-150, 358), Vector2(-42, 312), Vector2(95, 350), Vector2(255, 334)]
const SUMMIT := Vector2(26, -318)
const FROZEN := Vector2(-97, -258)
const TREE := Vector2(-48, 38)
const LIGHTHOUSE := Vector2(143, 235)
const VAULT := Vector2(-242, 112)
const CANYON := Vector2(278, 20)
const TEMPLES := [
	Vector2(-274, -36),
	Vector2(-263, 105),
	Vector2(-155, 198),
	Vector2(201, -192),
	Vector2(314, -40),
	Vector2(-200, -275),
	Vector2(227, 202),
	Vector2(84, 51)
]
const CAVES := [
	Vector2(-35, 23),
	Vector2(62, -178),
	Vector2(-236, -20),
	Vector2(-58, -112),
	Vector2(-242, 139),
	Vector2(233, 37),
	Vector2(85, -253),
	Vector2(25, 233),
	Vector2(-96, 52),
	Vector2(109, -137),
	Vector2(-156, -10),
	Vector2(-222, -149),
	Vector2(-124, -148),
	Vector2(-283, 189),
	Vector2(-188, 112),
	Vector2(314, 95),
	Vector2(314, -147),
	Vector2(-24, -267),
	Vector2(201, 234),
	Vector2(-163, 225)
]
const FALLS := [
	Vector2(-58, -116),
	Vector2(-92, -106),
	Vector2(-206, -55),
	Vector2(-303, 27),
	Vector2(-255, -172),
	Vector2(130, 112),
	Vector2(220, -83),
	Vector2(-227, 193),
	Vector2(323, 155),
	Vector2(47, 202)
]
const HOUSES := [
	Vector2(38, -38),
	Vector2(53, -45),
	Vector2(-72, 18),
	Vector2(26, 68),
	Vector2(76, -178),
	Vector2(35, -180),
	Vector2(87, -194),
	Vector2(-211, -2),
	Vector2(-195, 18),
	Vector2(-294, -20),
	Vector2(-114, -51),
	Vector2(-117, -37),
	Vector2(-245, 98),
	Vector2(-214, 100),
	Vector2(-230, 89),
	Vector2(-200, 149),
	Vector2(-182, 166),
	Vector2(-269, 156),
	Vector2(203, 58),
	Vector2(217, 66),
	Vector2(301, 66),
	Vector2(107, -275),
	Vector2(122, -272),
	Vector2(139, -261),
	Vector2(115, -294),
	Vector2(149, -280),
	Vector2(114, 223),
	Vector2(94, 219),
	Vector2(-36, 222),
	Vector2(-75, 199)
]
const VIEWS := [
	Vector2(0, 0),
	Vector2(60, 39),
	Vector2(-50, 68),
	Vector2(39, -135),
	Vector2(79, -142),
	Vector2(40, -200),
	Vector2(-184, 45),
	Vector2(-305, -49),
	Vector2(-279, -121),
	Vector2(-34, -51),
	Vector2(-99, -66),
	Vector2(-72, -128),
	Vector2(-211, 77),
	Vector2(-261, 127),
	Vector2(-187, 200),
	Vector2(261, 20),
	Vector2(297, 20),
	Vector2(285, -140),
	SUMMIT,
	Vector2(-123, -293),
	Vector2(160, -315),
	Vector2(158, 241),
	Vector2(-99, 239),
	Vector2(-224, 241)
]
const LANDMARKS := {
	"First Windmill": Vector2(-24, -49),
	"Heartwood": TREE,
	"Stonefort": Vector2(60, -154),
	"North Watch": Vector2(49, -163),
	"Whisperwood Canopy": Vector2(-211, -2),
	"Lantern Grove": Vector2(-259, -10),
	"Mirrorlake Pier": Vector2(-46, -58),
	"Golden Isle": Vector2(-78, -82),
	"The Broken Arcade": Vector2(-210, 128),
	"The Archivist": Vector2(-246, 115),
	"Skyreach Crossing": CANYON,
	"Wind Spire": Vector2(293, -68),
	"Glassmere": FROZEN,
	"Last Hearth": Vector2(122, -272),
	"Azure Light": LIGHTHOUSE,
	"The Mariner": Vector2(-42, 283)
}
const STORIES := [
	"Grain from the valley fed eight cities. The sails still turn for them.",
	"The last watch opened the gates and lit the beacon for the boats.",
	"The keepers carried the seeds into the canopy when the roads flooded.",
	"Look below the lilies. The steps still lead to the old shore.",
	"The librarians moved their scrolls beneath the aqueduct before it fell.",
	"Pilgrims crossed the ravine on wings before the bridge was strung.",
	"From the summit we saw the sea take the southern roads.",
	"Five hilltops remain above the tide. We keep a light for each."
]


static func region(p: Vector2) -> int:
	if p.y > 210:
		return 7
	if p.y < -222:
		return 6
	if p.x > 182:
		return 5
	if p.x < -135:
		return 4 if p.y > 62 else 2
	if p.distance_to(Vector2(-58, -84)) < 54:
		return 3
	if p.y < -105:
		return 1
	return 0


static func snow(p: Vector2) -> bool:
	return p.y < -222 or p.distance_to(FROZEN) < 23


static func in_gust(p: Vector2) -> bool:
	return p.distance_to(Vector2(279, 15)) < 6 or p.distance_to(Vector2(293, -68)) < 5
