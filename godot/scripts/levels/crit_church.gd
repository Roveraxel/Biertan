## Criț: a wide nave of painted benches, a gilt Baroque altar and carpets hung on the walls.
extends ChurchHall

func build() -> void:
	title = "THE CHURCH OF CRIȚ"
	subtitle = "Criț · Deutsch-Kreuz"
	ext = "crit"; ground = Color("0c0b10")
	rng = NetRandom.new(1190)
	hall("crit", 784, 758, -7.7692, -9.5)
	add_torch(m(0, 13.0), 420.0, Color(1, 0.72, 0.4), 0.75)
	add_torch(m(0, 0), 700.0, Color(1, 0.8, 0.55), 0.35)
	lore("carpets", "Carpets", m(-6.6, 8.3), ["Anatolian carpets hang over the galleries and the pew-ends, red and blue, gifts from men who traded east and came home with more than they took.",
		"Each family knows its own. A stranger who sits on the wrong one is told so, kindly, at length."])
	lore("benches", "Painted benches", m(1.2, -3), ["Blue on the left, green on the right, flowers painted on the panels in a hand that was fond of tulips. Initials and years are cut into the backs."])
