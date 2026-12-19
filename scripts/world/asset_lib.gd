class_name AssetLib
extends RefCounted
## Jalur untuk aset 3D asli. Letakkan model .glb/.gltf di assets/models/ dengan nama
## berikut dan game otomatis memakainya menggantikan versi prosedural:
##   car.glb, tree.glb, bench.glb, streetlamp.glb
## Gunakan hanya aset buatan sendiri atau berlisensi jelas (mis. CC0).

const DIR := "res://assets/models/"


static func scene(model_name: String) -> PackedScene:
	for ext in [".glb", ".gltf"]:
		var path: String = DIR + model_name + ext
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res is PackedScene:
				return res
	return null
