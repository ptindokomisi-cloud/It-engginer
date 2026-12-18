class_name ApartmentInterior
extends RefCounted
## Perabot apartemen pemain (lantai dasar). Koordinat relatif terhadap origin gedung.
## Ruang dalam: x -11.6..11.6, z -9.6..9.6 (pintu di tengah dinding depan, +Z).


static func furnish(building: Building) -> ComputerStation:
	var wood := Geo.mat(Color(0.55, 0.42, 0.3), 0.7)
	var fabric := Geo.mat(Color(0.28, 0.38, 0.5), 0.95)
	var light_fabric := Geo.mat(Color(0.85, 0.85, 0.88), 0.95)
	var metal := Geo.mat(Color(0.75, 0.77, 0.8), 0.35, 0.6)
	var dark := Geo.mat(Color(0.15, 0.16, 0.19), 0.6)

	# Meja komputer (sudut belakang kiri).
	var station := ComputerStation.new()
	station.position = Vector3(-8.0, 0.0, -9.1)
	building.add_child(station)
	station.build()

	# Tempat tidur (sudut belakang kanan).
	Geo.box(building, Vector3(2.0, 0.4, 2.2), Vector3(7.6, 0.2, -8.4), wood)
	Geo.box(building, Vector3(1.9, 0.2, 2.1), Vector3(7.6, 0.5, -8.4), light_fabric, false)
	Geo.box(building, Vector3(1.9, 0.08, 1.2), Vector3(7.6, 0.64, -7.9), fabric, false)
	Geo.box(building, Vector3(0.7, 0.12, 0.35), Vector3(7.6, 0.66, -9.3), light_fabric, false)

	# Lemari pakaian dan rak buku di dinding.
	Geo.box(building, Vector3(0.6, 2.2, 1.6), Vector3(11.3, 1.1, -3.5), wood)
	Geo.box(building, Vector3(0.4, 1.9, 2.0), Vector3(-11.4, 0.95, -3.0), wood)
	var book_colors := [Color(0.8, 0.25, 0.25), Color(0.25, 0.5, 0.8), Color(0.9, 0.75, 0.25), Color(0.3, 0.65, 0.4)]
	for i in 8:
		Geo.box(building, Vector3(0.04, 0.3, 0.22),
				Vector3(-11.19, 0.55 + 0.45 * (i % 3), -3.8 + 0.22 * i),
				Geo.mat(book_colors[i % book_colors.size()], 0.8), false)

	# Dapur kecil di dinding kiri.
	Geo.box(building, Vector3(0.6, 0.9, 3.0), Vector3(-11.2, 0.45, 3.0), light_fabric)
	Geo.box(building, Vector3(0.64, 0.05, 3.04), Vector3(-11.2, 0.925, 3.0), dark, false)
	Geo.box(building, Vector3(0.7, 1.8, 0.7), Vector3(-11.2, 0.9, 5.2), metal)

	# Area duduk: karpet, sofa, meja kecil.
	Geo.box(building, Vector3(3.2, 0.02, 2.2), Vector3(4.0, 0.03, 2.0), Geo.mat(Color(0.5, 0.25, 0.3), 1.0), false)
	Geo.box(building, Vector3(2.2, 0.45, 0.9), Vector3(4.0, 0.225, 3.2), fabric)
	Geo.box(building, Vector3(2.2, 0.55, 0.2), Vector3(4.0, 0.7, 3.65), fabric)
	Geo.box(building, Vector3(1.0, 0.4, 0.6), Vector3(4.0, 0.2, 1.4), wood)
	return station
