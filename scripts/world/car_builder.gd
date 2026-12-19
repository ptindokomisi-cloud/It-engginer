class_name CarBuilder
extends RefCounted
## Menambahkan mobil (sedan sederhana tapi berdetail) ke MeshBatch. Panjang ~4.4 m, depan = -Z lokal.

const COLORS: Array[Color] = [
	Color(0.75, 0.1, 0.1), Color(0.1, 0.25, 0.6), Color(0.85, 0.85, 0.87),
	Color(0.1, 0.1, 0.12), Color(0.55, 0.57, 0.6), Color(0.85, 0.65, 0.1),
	Color(0.1, 0.4, 0.3),
]


static func add(batch: MeshBatch, origin: Vector3, yaw: float, color_index: int) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var paint := Mats.flat(COLORS[color_index % COLORS.size()], 0.25, 0.55)
	var glass := Mats.glass(Color(0.06, 0.09, 0.12))
	var dark := Mats.flat(Color(0.05, 0.05, 0.06), 0.7)
	var chrome := Mats.flat(Color(0.8, 0.82, 0.85), 0.2, 0.9)
	var head := Mats.emissive(Color(1.0, 0.95, 0.8), 1.2)
	var tail := Mats.emissive(Color(1.0, 0.1, 0.08), 1.5)

	# Bodi bawah dan kap/bagasi
	batch.box_b(Vector3(1.85, 0.5, 4.3), origin + bs * Vector3(0.0, 0.58, 0.0), paint, bs)
	batch.box_b(Vector3(1.8, 0.16, 1.1), origin + bs * Vector3(0.0, 0.88, -1.55), paint, bs)
	batch.box_b(Vector3(1.8, 0.16, 0.9), origin + bs * Vector3(0.0, 0.88, 1.65), paint, bs)
	# Kabin
	batch.box_b(Vector3(1.62, 0.46, 2.0), origin + bs * Vector3(0.0, 1.14, 0.2), glass, bs)
	batch.box_b(Vector3(1.6, 0.06, 1.7), origin + bs * Vector3(0.0, 1.4, 0.2), paint, bs)
	for sx in [-1.0, 1.0]:
		for pz in [-0.55, 0.0, 0.55, 0.95]:
			batch.box_b(Vector3(0.05, 0.5, 0.06), origin + bs * Vector3(sx * 0.82, 1.14, 0.2 + pz * 0.9), paint, bs)
	# Kaca depan/belakang miring
	batch.box_b(Vector3(1.55, 0.05, 0.75), origin + bs * Vector3(0.0, 1.17, -0.92), glass,
			bs * Basis.from_euler(Vector3(0.75, 0.0, 0.0)))
	batch.box_b(Vector3(1.55, 0.05, 0.65), origin + bs * Vector3(0.0, 1.17, 1.3), glass,
			bs * Basis.from_euler(Vector3(-0.8, 0.0, 0.0)))
	# Bumper, lampu, plat
	batch.box_b(Vector3(1.88, 0.18, 0.14), origin + bs * Vector3(0.0, 0.4, -2.18), dark, bs)
	batch.box_b(Vector3(1.88, 0.18, 0.14), origin + bs * Vector3(0.0, 0.4, 2.18), dark, bs)
	for sx in [-1.0, 1.0]:
		batch.box_b(Vector3(0.38, 0.1, 0.05), origin + bs * Vector3(sx * 0.62, 0.68, -2.16), head, bs)
		batch.box_b(Vector3(0.38, 0.1, 0.05), origin + bs * Vector3(sx * 0.62, 0.68, 2.16), tail, bs)
		batch.box_b(Vector3(0.12, 0.1, 0.18), origin + bs * Vector3(sx * 0.98, 0.98, -0.7), paint, bs)
	batch.box_b(Vector3(0.5, 0.12, 0.02), origin + bs * Vector3(0.0, 0.5, -2.2), chrome, bs)
	# Roda
	var wheel_basis := bs * Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5))
	for sx in [-1.0, 1.0]:
		for wz in [-1.38, 1.38]:
			var wp := origin + bs * Vector3(sx * 0.93, 0.33, wz)
			batch.cyl_b(0.33, 0.24, wp, dark, wheel_basis, 14)
			batch.cyl_b(0.19, 0.25, wp, chrome, wheel_basis, 10)
