class_name Spikes
## Erzeugt von tools/make_spike_sprites.py, nicht von Hand ändern.
## Welche Dornen und Hörner je Schadensstufe an welchem Sprite sitzen.

const SHEET := preload("res://assets/spikes.png")
## Name des Sprites: je Stufe erst die Ebene dahinter, dann die davor. Eine Ebene ist
## der Ausschnitt aus SHEET und sein Ort, von der linken oberen Ecke des Sprites aus.
const PARTS: Dictionary[StringName, Array] = {
	&"beamer_body": [
		[[Rect2(136, 786, 19, 11), Vector2(-1, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(164, 706, 25, 16), Vector2(-4, -3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(163, 605, 29, 20), Vector2(-6, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"bearer_fist": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(98, 811, 9, 8), Vector2(0, 4)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(104, 786, 11, 11), Vector2(-1, 3)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(70, 772, 13, 12), Vector2(-2, 3)]],
	],
	&"bearer_head_back": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(168, 757, 20, 13), Vector2(-4, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(190, 706, 22, 16), Vector2(-5, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"bearer_head_front": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(168, 757, 20, 13), Vector2(-4, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(190, 706, 22, 16), Vector2(-5, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"bearer_shield_back": [
		[[Rect2(156, 786, 27, 11), Vector2(-4, -3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(40, 560, 31, 22), Vector2(-6, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(67, 509, 33, 24), Vector2(-7, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"bearer_shield_front": [
		[[Rect2(156, 786, 27, 11), Vector2(-4, -3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(40, 560, 31, 22), Vector2(-6, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(67, 509, 33, 24), Vector2(-7, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"bearer_shield_side": [
		[[Rect2(184, 786, 6, 11), Vector2(1, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(202, 126, 8, 36), Vector2(0, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(198, 79, 8, 40), Vector2(0, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"bomber_body_back": [
		[[Rect2(53, 811, 25, 9), Vector2(-3, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(100, 688, 31, 17), Vector2(-6, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(147, 509, 35, 24), Vector2(-8, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"bomber_body_front": [
		[[Rect2(53, 811, 25, 9), Vector2(-3, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(100, 688, 31, 17), Vector2(-6, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(147, 509, 35, 24), Vector2(-8, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"burrower_body_back": [
		[[Rect2(55, 799, 23, 10), Vector2(-3, 8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(225, 724, 27, 15), Vector2(-5, 3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 648, 29, 19), Vector2(-6, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"burrower_body_front": [
		[[Rect2(55, 799, 23, 10), Vector2(-3, 8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(225, 724, 27, 15), Vector2(-5, 3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 648, 29, 19), Vector2(-6, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"burrower_claw_left": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(36, 831, 10, 5), Vector2(-5, 2)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(120, 772, 13, 12), Vector2(-6, -3)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(18, 688, 17, 17), Vector2(-10, -8)]],
	],
	&"burrower_claw_right": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(25, 831, 10, 5), Vector2(4, 2)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(106, 772, 13, 12), Vector2(2, -3)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 688, 17, 17), Vector2(2, -8)]],
	],
	&"charger_head_back": [
		[[Rect2(123, 757, 29, 13), Vector2(-1, 6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(208, 371, 35, 27), Vector2(-4, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(217, 273, 39, 32), Vector2(-6, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"charger_head_front": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(123, 757, 29, 13), Vector2(-1, 6)]],
		[[Rect2(192, 741, 35, 14), Vector2(-4, -5)], [Rect2(96, 706, 33, 16), Vector2(-3, 6)]],
		[[Rect2(217, 668, 39, 17), Vector2(-6, -8)], [Rect2(207, 627, 35, 19), Vector2(-4, 5)]],
	],
	&"final_bombard_body": [
		[[Rect2(35, 706, 60, 17), Vector2(-5, -3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 371, 70, 28), Vector2(-10, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(123, 126, 78, 37), Vector2(-14, -17)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_bombard_head_back": [
		[[Rect2(0, 668, 36, 19), Vector2(-3, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(71, 371, 48, 28), Vector2(-9, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 273, 52, 33), Vector2(-11, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_bombard_head_front": [
		[[Rect2(0, 668, 36, 19), Vector2(-3, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(71, 371, 48, 28), Vector2(-9, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 273, 52, 33), Vector2(-11, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_bombard_lens": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(139, 668, 28, 18), Vector2(-5, 7)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(120, 371, 32, 28), Vector2(-7, 4)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(53, 273, 38, 33), Vector2(-10, 3)]],
	],
	&"final_colossus_body": [
		[[Rect2(212, 560, 42, 22), Vector2(-1, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(58, 307, 56, 32), Vector2(-8, -18)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(64, 126, 58, 37), Vector2(-9, -22)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_colossus_fist": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(51, 757, 16, 14), Vector2(1, 9)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 627, 20, 20), Vector2(-1, 8)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(169, 535, 24, 23), Vector2(-3, 7)]],
	],
	&"final_colossus_head_back": [
		[[Rect2(112, 741, 38, 15), Vector2(-5, 9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(105, 340, 46, 28), Vector2(-9, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(179, 166, 52, 35), Vector2(-12, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_colossus_head_front": [
		[[Rect2(112, 741, 38, 15), Vector2(-5, 9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(105, 340, 46, 28), Vector2(-9, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(179, 166, 52, 35), Vector2(-12, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_drill_body": [
		[[Rect2(68, 757, 54, 14), Vector2(-6, 1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(164, 307, 66, 31), Vector2(-12, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(112, 203, 76, 35), Vector2(-17, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_drill_claw_left": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 822, 18, 8), Vector2(-9, 5)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 605, 24, 21), Vector2(-12, -5)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(126, 273, 33, 33), Vector2(-20, -16)]],
	],
	&"final_drill_claw_right": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(230, 811, 18, 8), Vector2(9, 5)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(213, 583, 24, 21), Vector2(6, -5)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(92, 273, 33, 33), Vector2(5, -16)]],
	],
	&"final_drill_head_back": [
		[[Rect2(151, 741, 40, 15), Vector2(-5, 13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 456, 50, 26), Vector2(-10, 3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(160, 273, 56, 33), Vector2(-13, -3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_drill_head_front": [
		[[Rect2(151, 741, 40, 15), Vector2(-5, 13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 456, 50, 26), Vector2(-10, 3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(160, 273, 56, 33), Vector2(-13, -3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_geode_head_back": [
		[[Rect2(25, 605, 40, 21), Vector2(-1, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(153, 371, 54, 28), Vector2(-8, -13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(69, 166, 60, 36), Vector2(-11, -20)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_geode_head_front": [
		[[Rect2(25, 605, 40, 21), Vector2(-1, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(153, 371, 54, 28), Vector2(-8, -13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(69, 166, 60, 36), Vector2(-11, -20)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_leaper_body": [
		[[Rect2(212, 560, 42, 22), Vector2(-1, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(58, 307, 56, 32), Vector2(-8, -18)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(64, 126, 58, 37), Vector2(-9, -22)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_leaper_fist": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(51, 757, 16, 14), Vector2(1, 9)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 627, 20, 20), Vector2(-1, 8)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(169, 535, 24, 23), Vector2(-3, 7)]],
	],
	&"final_leaper_head_back": [
		[[Rect2(208, 483, 14, 25), Vector2(11, -12)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(115, 307, 48, 32), Vector2(-6, -18)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 203, 54, 35), Vector2(-9, -20)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_leaper_head_front": [
		[[Rect2(208, 483, 14, 25), Vector2(11, -12)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(115, 307, 48, 32), Vector2(-6, -18)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 203, 54, 35), Vector2(-9, -20)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_leaper_shield_back": [
		[[Rect2(84, 627, 52, 20), Vector2(-7, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(137, 79, 60, 42), Vector2(-11, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(59, 79, 64, 46), Vector2(-13, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_leaper_shield_front": [
		[[Rect2(84, 627, 52, 20), Vector2(-7, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(137, 79, 60, 42), Vector2(-11, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(59, 79, 64, 46), Vector2(-13, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_leaper_shield_side": [
		[[Rect2(165, 583, 10, 21), Vector2(3, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(15, 0, 12, 70), Vector2(2, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 0, 14, 78), Vector2(1, -19)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_priest_blade": [
		[[Rect2(79, 786, 24, 12), Vector2(-5, 5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 706, 34, 17), Vector2(-10, 1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(137, 627, 38, 20), Vector2(-12, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_priest_body": [
		[[Rect2(145, 724, 52, 16), Vector2(-3, 3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 509, 66, 25), Vector2(-10, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(158, 239, 76, 33), Vector2(-15, -12)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_priest_head_back": [
		[[Rect2(176, 583, 36, 21), Vector2(-3, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(152, 340, 50, 28), Vector2(-10, -13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(55, 203, 56, 35), Vector2(-13, -19)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_priest_head_front": [
		[[Rect2(176, 583, 36, 21), Vector2(-3, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(152, 340, 50, 28), Vector2(-10, -13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(55, 203, 56, 35), Vector2(-13, -19)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_priest_stone": [
		[[Rect2(198, 724, 8, 16), Vector2(3, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(53, 126, 10, 38), Vector2(2, -12)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(124, 79, 12, 46), Vector2(1, -16)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_thunder_body": [
		[[Rect2(21, 627, 62, 20), Vector2(-3, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(68, 483, 70, 25), Vector2(-7, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 239, 78, 33), Vector2(-11, -16)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_thunder_foot": [
		[[Rect2(191, 811, 38, 8), Vector2(-7, 15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(165, 799, 46, 10), Vector2(-11, 14)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 811, 46, 10), Vector2(-11, 14)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_thunder_head_back": [
		[[Rect2(194, 535, 58, 23), Vector2(-2, 14)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(130, 0, 68, 52), Vector2(-7, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(28, 0, 78, 64), Vector2(-12, -16)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"final_thunder_head_front": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(194, 535, 58, 23), Vector2(-2, 14)]],
		[[Rect2(139, 483, 68, 25), Vector2(-7, -9)], [Rect2(0, 340, 64, 30), Vector2(-5, 13)]],
		[[Rect2(79, 239, 78, 33), Vector2(-12, -16)], [Rect2(0, 166, 68, 36), Vector2(-7, 12)]],
	],
	&"guardian_body": [
		[[Rect2(47, 772, 22, 12), Vector2(-1, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(168, 668, 28, 17), Vector2(-4, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(176, 627, 30, 19), Vector2(-5, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"guardian_fist": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(98, 811, 9, 8), Vector2(0, 4)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(104, 786, 11, 11), Vector2(-1, 3)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(70, 772, 13, 12), Vector2(-2, 3)]],
	],
	&"jumper_foot": [
		[[Rect2(0, 831, 24, 5), Vector2(-4, 2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(19, 822, 28, 7), Vector2(-6, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(48, 822, 30, 7), Vector2(-7, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"jumper_head_back": [
		[[Rect2(228, 741, 8, 14), Vector2(6, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(65, 668, 28, 18), Vector2(-4, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(94, 605, 30, 20), Vector2(-5, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"jumper_head_front": [
		[[Rect2(228, 741, 8, 14), Vector2(6, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(65, 668, 28, 18), Vector2(-4, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(94, 605, 30, 20), Vector2(-5, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_bombard_body": [
		[[Rect2(0, 772, 46, 13), Vector2(-4, -2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(34, 583, 54, 21), Vector2(-8, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(166, 400, 58, 27), Vector2(-10, -12)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_bombard_head_back": [
		[[Rect2(22, 757, 28, 14), Vector2(-3, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(89, 583, 34, 21), Vector2(-6, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(166, 428, 38, 26), Vector2(-8, -12)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_bombard_head_front": [
		[[Rect2(22, 757, 28, 14), Vector2(-3, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(89, 583, 34, 21), Vector2(-6, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(166, 428, 38, 26), Vector2(-8, -12)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_bombard_lens": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(89, 741, 22, 15), Vector2(-4, 5)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(185, 560, 26, 22), Vector2(-6, 3)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(205, 428, 28, 26), Vector2(-7, 2)]],
	],
	&"mini_colossus_body": [
		[[Rect2(132, 688, 32, 17), Vector2(-1, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(183, 509, 42, 24), Vector2(-6, -13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(38, 400, 44, 27), Vector2(-7, -16)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_colossus_fist": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(229, 786, 14, 11), Vector2(0, 7)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(213, 706, 16, 16), Vector2(-1, 6)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(165, 688, 20, 17), Vector2(-3, 6)]],
	],
	&"mini_colossus_head_back": [
		[[Rect2(223, 772, 29, 12), Vector2(-4, 7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(112, 560, 35, 22), Vector2(-7, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(65, 340, 39, 28), Vector2(-9, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_colossus_head_front": [
		[[Rect2(223, 772, 29, 12), Vector2(-4, 7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(112, 560, 35, 22), Vector2(-7, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(65, 340, 39, 28), Vector2(-9, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_drill_body": [
		[[Rect2(0, 799, 40, 11), Vector2(-4, 1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(59, 535, 52, 24), Vector2(-10, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 428, 58, 27), Vector2(-13, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_drill_claw_left": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(221, 822, 15, 6), Vector2(-8, 4)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(205, 688, 18, 17), Vector2(-9, -4)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 483, 26, 25), Vector2(-16, -12)]],
	],
	&"mini_drill_claw_right": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(205, 822, 15, 6), Vector2(7, 4)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(186, 688, 18, 17), Vector2(5, -4)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(205, 456, 26, 25), Vector2(4, -12)]],
	],
	&"mini_drill_head_back": [
		[[Rect2(48, 786, 30, 12), Vector2(-4, 10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(205, 605, 36, 20), Vector2(-7, 2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(27, 483, 40, 25), Vector2(-9, -2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_drill_head_front": [
		[[Rect2(48, 786, 30, 12), Vector2(-4, 10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(205, 605, 36, 20), Vector2(-7, 2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(27, 483, 40, 25), Vector2(-9, -2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_geode_head_back": [
		[[Rect2(114, 724, 30, 16), Vector2(-1, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(124, 583, 40, 21), Vector2(-6, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(59, 428, 46, 27), Vector2(-9, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_geode_head_front": [
		[[Rect2(114, 724, 30, 16), Vector2(-1, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(124, 583, 40, 21), Vector2(-6, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(59, 428, 46, 27), Vector2(-9, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_leaper_body": [
		[[Rect2(132, 688, 32, 17), Vector2(-1, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(183, 509, 42, 24), Vector2(-6, -13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(38, 400, 44, 27), Vector2(-7, -16)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_leaper_fist": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(229, 786, 14, 11), Vector2(0, 7)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(213, 706, 16, 16), Vector2(-1, 6)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(165, 688, 20, 17), Vector2(-3, 6)]],
	],
	&"mini_leaper_head_back": [
		[[Rect2(193, 605, 11, 20), Vector2(8, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(110, 456, 37, 25), Vector2(-5, -14)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(83, 400, 41, 27), Vector2(-7, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_leaper_head_front": [
		[[Rect2(193, 605, 11, 20), Vector2(8, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(110, 456, 37, 25), Vector2(-5, -14)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(83, 400, 41, 27), Vector2(-7, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_leaper_shield_back": [
		[[Rect2(48, 741, 40, 15), Vector2(-6, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 307, 46, 32), Vector2(-9, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(130, 166, 48, 35), Vector2(-10, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_leaper_shield_front": [
		[[Rect2(48, 741, 40, 15), Vector2(-6, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 307, 46, 32), Vector2(-9, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(130, 166, 48, 35), Vector2(-10, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_leaper_shield_side": [
		[[Rect2(49, 724, 8, 16), Vector2(2, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(119, 0, 10, 53), Vector2(1, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(107, 0, 11, 59), Vector2(0, -14)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_priest_blade": [
		[[Rect2(79, 811, 18, 9), Vector2(-4, 4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(189, 757, 24, 13), Vector2(-7, 1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(58, 724, 28, 16), Vector2(-9, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_priest_body": [
		[[Rect2(0, 786, 40, 12), Vector2(-3, 2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(198, 648, 50, 19), Vector2(-8, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(148, 456, 56, 25), Vector2(-11, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_priest_head_back": [
		[[Rect2(87, 724, 26, 16), Vector2(-2, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(148, 560, 36, 22), Vector2(-7, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(125, 400, 40, 27), Vector2(-9, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_priest_head_front": [
		[[Rect2(87, 724, 26, 16), Vector2(-2, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(148, 560, 36, 22), Vector2(-7, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(125, 400, 40, 27), Vector2(-9, -15)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_priest_stone": [
		[[Rect2(41, 786, 6, 12), Vector2(2, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(157, 428, 8, 26), Vector2(1, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(47, 307, 10, 32), Vector2(0, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_thunder_body": [
		[[Rect2(0, 724, 48, 16), Vector2(-3, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(92, 648, 52, 19), Vector2(-5, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(51, 456, 58, 25), Vector2(-8, -12)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_thunder_foot": [
		[[Rect2(176, 822, 28, 7), Vector2(-5, 11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(117, 811, 36, 8), Vector2(-9, 10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(154, 811, 36, 8), Vector2(-9, 10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_thunder_head_back": [
		[[Rect2(94, 668, 44, 18), Vector2(-2, 10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 126, 52, 39), Vector2(-6, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 79, 58, 46), Vector2(-9, -11)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mini_thunder_head_front": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(94, 668, 44, 18), Vector2(-2, 10)]],
		[[Rect2(145, 648, 52, 19), Vector2(-6, -7)], [Rect2(120, 535, 48, 23), Vector2(-4, 9)]],
		[[Rect2(0, 535, 58, 24), Vector2(-9, -11)], [Rect2(106, 428, 50, 26), Vector2(-5, 9)]],
	],
	&"mite_body": [
		[[Rect2(108, 811, 8, 8), Vector2(-3, 1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(145, 799, 19, 10), Vector2(-5, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(200, 772, 22, 12), Vector2(-6, -2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"mortar_body": [
		[[Rect2(97, 799, 29, 10), Vector2(-3, -2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(130, 706, 33, 16), Vector2(-5, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(125, 605, 37, 20), Vector2(-7, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"orbiter_blade": [
		[[Rect2(79, 822, 13, 7), Vector2(-3, 2)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(79, 799, 17, 10), Vector2(-5, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(116, 786, 19, 11), Vector2(-6, -1)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"orbiter_mask_back": [
		[[Rect2(134, 772, 19, 12), Vector2(-2, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 741, 25, 15), Vector2(-5, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(30, 648, 27, 19), Vector2(-6, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"orbiter_mask_front": [
		[[Rect2(134, 772, 19, 12), Vector2(-2, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 741, 25, 15), Vector2(-5, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(30, 648, 27, 19), Vector2(-6, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"sleeper_head_back": [
		[[Rect2(127, 799, 17, 10), Vector2(-2, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 757, 21, 14), Vector2(-4, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(74, 688, 25, 17), Vector2(-6, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"sleeper_head_front": [
		[[Rect2(127, 799, 17, 10), Vector2(-2, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 757, 21, 14), Vector2(-4, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(74, 688, 25, 17), Vector2(-6, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"sleeper_wing_left": [
		[[Rect2(192, 772, 7, 12), Vector2(6, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(92, 560, 19, 22), Vector2(-6, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(124, 509, 22, 24), Vector2(-8, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"sleeper_wing_right": [
		[[Rect2(184, 772, 7, 12), Vector2(2, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(72, 560, 19, 22), Vector2(2, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(101, 509, 22, 24), Vector2(1, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"splitter_left": [
		[[Rect2(191, 786, 10, 11), Vector2(-2, -3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 583, 16, 21), Vector2(-7, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 400, 18, 27), Vector2(-9, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"splitter_right": [
		[[Rect2(202, 786, 10, 11), Vector2(4, -3)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(17, 583, 16, 21), Vector2(3, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(19, 400, 18, 27), Vector2(3, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"stomper_body": [
		[[Rect2(154, 772, 29, 12), Vector2(1, -5)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(36, 688, 37, 17), Vector2(-3, -9)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 560, 39, 22), Vector2(-4, -13)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"stomper_head_back": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(153, 757, 14, 13), Vector2(-1, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"stomper_head_front": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(153, 757, 14, 13), Vector2(-1, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"stomper_leg": [
		[[Rect2(93, 822, 24, 7), Vector2(-5, 10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(118, 822, 28, 7), Vector2(-7, 10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(147, 822, 28, 7), Vector2(-7, 10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"summoner_hood_back": [
		[[Rect2(213, 786, 15, 11), Vector2(0, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(26, 741, 21, 15), Vector2(-3, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(58, 648, 25, 19), Vector2(-5, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"summoner_hood_front": [
		[[Rect2(213, 786, 15, 11), Vector2(0, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(26, 741, 21, 15), Vector2(-3, -7)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(58, 648, 25, 19), Vector2(-5, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"summoner_stone": [
		[[Rect2(47, 811, 5, 9), Vector2(1, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(84, 648, 7, 19), Vector2(0, -6)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(112, 535, 7, 23), Vector2(0, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"turret_body": [
		[[Rect2(84, 772, 21, 12), Vector2(-2, -4)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(37, 668, 27, 18), Vector2(-5, -8)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
		[[Rect2(66, 605, 27, 20), Vector2(-5, -10)], [Rect2(0, 0, 0, 0), Vector2(0, 0)]],
	],
	&"turret_lens": [
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(41, 799, 13, 10), Vector2(-2, 3)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(207, 724, 17, 15), Vector2(-4, 1)]],
		[[Rect2(0, 0, 0, 0), Vector2(0, 0)], [Rect2(197, 668, 19, 17), Vector2(-5, 1)]],
	],
}
