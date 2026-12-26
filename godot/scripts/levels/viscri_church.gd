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
	lore("pulpit", "Pulpit", m(-5.7, 5.4), ["(Oak. There's a dent in the rail where one of them used to bring his fist down.)"])
	lore("altar_v", "Altar", m(0, 9.4), ["(He's got one hand on a child's head. The gold's come off just there. Everybody's touched it.)", "(One of the angels has got a new wing. It isn't the same wood.)"])
	lore("bench", "Benches", m(1.1, 0.4), ["(Men on the left, women on the right. The backs are straight, so that nobody sleeps. Somebody's scratched a sheep on the last one. It took him several Sundays.)"])
