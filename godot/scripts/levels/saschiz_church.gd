## Saschiz: a tall hall church; one row of slender piers down the middle, stone floor, a late Gothic triptych.
extends ChurchHall

func build() -> void:
	title = "THE CHURCH OF SASCHIZ"
	subtitle = "Saschiz · Keisd"
	ext = "saschiz"; ground = Color("0c0b10")
	rng = NetRandom.new(1190)
	hall("saschiz", 926, 808, -8.0192, -10.5)
	add_torch(m(0, 13.5), 440.0, Color(1, 0.8, 0.55), 0.7)
	add_torch(m(0, 0), 740.0, Color(0.9, 0.85, 0.7), 0.4)
	lore("triptych", "Winged altar", m(0, 12.6), ["(Saint Stephen in the middle. He's holding the stones they killed him with, the way you'd hold eggs.)", "(It's new. You can still smell the oil. The church isn't finished and they've already paid for the gold.)"])
	lore("piers", "Slender pier", m(0.9, -1.8), ["(There's one row of them, straight up the middle. Wherever you sit you can't see something.)"])
