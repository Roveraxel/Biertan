## Viscri: the white church. Whitewashed walls, a plain single nave, scrubbed plank floor and a painted pulpit.
extends ChurchHall

func build() -> void:
	title = "THE WHITE CHURCH"
	subtitle = "Viscri · Deutsch-Weißkirch"
	ext = "viscri"; ground = Color("0c0b10")
	rng = NetRandom.new(1190)
	hall("viscri", 704, 748, -8.0192, -9.0)
	add_torch(m(0, 13.0), 420.0, Color(1, 0.86, 0.66), 0.8)
	add_torch(m(0, 0), 700.0, Color(1, 0.92, 0.78), 0.5)
	lore("pulpit", "Pulpit", m(-5.7, 5.4), ["A wooden pulpit with a roof like a hat. Painted panels, red and blue, rubbed pale where preachers' hands held on.",
		"Behind it the wall is whitewashed so many times it has gone soft at the corners, like a loaf."])
	lore("bench", "Benches", m(1.1, 0.4), ["Scrubbed plain benches. The men sat on the left, the women on the right, and in winter the whole village breathed on the same candle."])
