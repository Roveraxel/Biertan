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
	lore("carpets", "Carpets", m(-6.6, 8.3), ["(Carpets, from the Turks. You buy them in Brașov and give them to the church, so that people know you've been to Brașov.)", "(There's a mark in chalk under each one. That's whose.)"])
	lore("altar_c", "Winged altar", m(0, 11.6), ["(Saint Helena with the Cross. Half the village is kneeling round it, and somebody's painted them from life. You've bought eggs from the one on the left.)"])
	lore("benches", "Benches", m(1.2, -3), ["(Plain oak. The end one's got initials in it, and under the initials another hand's written: STOP THAT.)"])
