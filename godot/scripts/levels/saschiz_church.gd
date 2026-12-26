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
	lore("triptych", "Winged altar", m(0, 12.6), ["Three gilded panels, the wings half open, as they were left on the last feast day. The paint under the gold is older than the village charter.",
		"The faces on the saints are Saxon faces: broad, careful, a little tired."])
	lore("piers", "Slender pier", m(0.9, -1.8), ["One row of tall piers holds the vault up, like a line of men carrying a roof across a river. The ribs meet overhead in a net, thin as a spider's."])
