## What everything is made of.
class_name Mats
const T := "res://assets/tex/"
static var _c := {}

static func surf(tex: String, mean: Vector3, size: float, rough := 0.9, bump := 1.0, chroma := 0.35, dirt := 0.0, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/surface.gdshader")
	m.set_shader_parameter("tex", load(T + tex + "_diff_1k.jpg")); m.set_shader_parameter("nor", load(T + tex + "_nor_gl_1k.jpg"))
	for k: Array in [["mean", mean], ["size", size], ["rough", rough], ["bump", bump], ["chroma", chroma], ["dirt", dirt], ["metal", metal]]: m.set_shader_parameter(k[0], k[1])
	return m

static func town(name: String) -> Material:
	if _c.has(name): return _c[name]
	var pl := Vector3(0.169, 0.102, 0.045); var st := Vector3(0.278, 0.23, 0.153); var wd := Vector3(0.328, 0.303, 0.253); var ti := Vector3(0.311, 0.086, 0.027)
	var m: Material
	match name:
		"plaster": m = surf("clay_plaster", pl, 3.7, 0.95, 1.5, 0.0, 0.85); m.set_shader_parameter("wear", 1.0); m.set_shader_parameter("under", load(T + "castle_wall_slates_diff_1k.jpg")); m.set_shader_parameter("under_n", load(T + "castle_wall_slates_nor_gl_1k.jpg"))
		"tiles": m = surf("clay_roof_tiles_02", ti, 2.3, 0.9, 1.3, 0.25); m.set_shader_parameter("moss", 1.0)
		"thatch": m = surf("straw", Vector3(0.237, 0.148, 0.061), 0.9, 1.0, 1.6, 0.3)
		"glazed", "shingle", "slate": m = surf("clay_roof_tiles_02", ti, 2.0, 0.6 if name == "glazed" else 0.88, 0.7, 0.0)
		"rock": m = surf("mossy_rock", Vector3(0.166, 0.159, 0.102), 2.6, 0.95, 1.8, 0.22)
		"stone", "rubble", "brick": m = surf("castle_wall_slates", st, 2.1 if name != "brick" else 1.1, 0.95, 1.5, 0.45, 0.5)
		"wood", "plankv", "shutter": m = surf("brown_planks_05", wd, 1.5 if name != "shutter" else 0.9, 0.9, 1.2, 0.12, 0.35)
		"metal": m = surf("clay_plaster", pl, 3.0, 0.42, 0.25, 0.0, 0.0, 0.7)
		"cloth": m = surf("clay_plaster", pl, 1.2, 1.0, 0.4, 0.0, 0.0); m.set_shader_parameter("thin", 0.55)
		"glass": m = ShaderMaterial.new(); m.shader = load("res://shaders/glass.gdshader")
		"ground": m = _c["lawn"]
		"leaf": m = surf("forest_leaves_02", Vector3(0.287, 0.176, 0.055), 0.8, 0.95, 1.4, 0.0)
		_: m = surf("clay_plaster", pl, 1.2, 0.88, 0.7, 0.0, 0.25)
	_c[name] = m
	return m

static func ground(rect: Vector4, lawn: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ground.gdshader")
	m.set_shader_parameter("mask", load("res://assets/ground_mask.png")); m.set_shader_parameter("rect", rect); m.set_shader_parameter("only_grass", lawn)
	for k: Array in [["cob", "cobblestone_floor_08"], ["dirt", "grass_path_2"]]:
		m.set_shader_parameter(k[0], load(T + k[1] + "_diff_1k.jpg")); m.set_shader_parameter(k[0] + "_n", load(T + k[1] + "_nor_gl_1k.jpg"))
	m.set_shader_parameter("gras", load(T + "grass_diff.jpg")); m.set_shader_parameter("gras_n", load(T + "grass_nor.jpg"))
	if lawn: _c["lawn"] = m
	return m

static func leaves(tex: String, sway: float, tuft: bool, tint := Vector3.ONE) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaves.gdshader")
	m.set_shader_parameter("tex", load(T + tex)); m.set_shader_parameter("sway", sway); m.set_shader_parameter("tuft", tuft); m.set_shader_parameter("tint", tint)
	return m

## People and things: painted corner by corner, with the weave of what they are made of.
static func thing(name: String) -> Material:
	if _c.has("t_" + name): return _c["t_" + name]
	if name in ["fur", "linen", "linen_s", "strand", "rag"]:
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/%s.gdshader" % name.get_slice("_", 0))
		if name.begins_with("linen"): sm.set_shader_parameter("weave", load(T + "linen_alb.png")); sm.set_shader_parameter("nor", load(T + "linen_nor.png"))
		if name == "linen_s": sm.set_shader_parameter("sleeve", 1.0)
		if name == "rag": sm.set_shader_parameter("weave", load(T + "linen_alb.png")); sm.set_shader_parameter("nor", load(T + "linen_nor.png"))
		_c["t_" + name] = sm; return sm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.85; m.metallic_specular = 0.3
	var weave := func(t: String, scale: float, depth: float, gain: float) -> void:
		m.albedo_texture = load(T + t + "_alb.png"); m.normal_enabled = true; m.normal_texture = load(T + t + "_nor.png"); m.normal_scale = depth; m.uv1_scale = Vector3(scale, scale, 1); m.albedo_color = Color(gain, gain, gain)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match name:
		"skin", "skin_f", "skin_o", "skin_z", "skin_m": m.albedo_texture = load(T + name + ".jpg"); m.normal_enabled = true; m.normal_texture = load(T + "skin_nor.png"); m.normal_scale = 0.8; m.roughness = 0.58; m.rim_enabled = true; m.rim = 0.25; m.rim_tint = 0.6
		"shirt": weave.call("linen", 9.0, 0.7, 1.9)
		"cloth": weave.call("linen", 12.0, 0.6, 2.4); m.metallic_specular = 0.05; m.roughness = 1.0
		"leather": weave.call("leather", 7.0, 0.5, 2.1); m.roughness = 0.6
		"hide": weave.call("leather", 8.0, 0.55, 2.1); m.roughness = 0.9
		"wool": weave.call("wool", 6.0, 1.6, 1.9); m.roughness = 1.0
		"strip_red", "strip_gold", "back_red", "back_gold":   # embroidery: thread over hide
			m.albedo_texture = load(T + name + ".png"); m.normal_enabled = true; m.normal_texture = load(T + name + "_nor.png"); m.normal_scale = 1.5; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5; m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE; m.alpha_antialiasing_edge = 0.3; m.roughness = 0.62; m.metallic_specular = 0.35; m.albedo_color = Color(1.25, 1.25, 1.25); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if "gold" in name: m.metallic = 0.45; m.roughness = 0.42; m.albedo_color = Color(1.7, 1.6, 1.4)
		"brass": m.metallic = 0.85; m.roughness = 0.38; m.albedo_color = Color(1.5, 1.5, 1.5)
		"hairs": m.roughness = 0.9; m.metallic_specular = 0.08; m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		"skinny": m.roughness = 0.42; m.metallic_specular = 0.4; m.rim_enabled = true; m.rim = 0.3
		"claw": m.roughness = 0.28; m.metallic_specular = 0.6
		"eye": m.roughness = 0.04; m.metallic_specular = 0.75; m.albedo_texture = load(T + "eye.jpg")
		"metal", "iron": m.metallic = 0.75; m.roughness = 0.42 if name == "metal" else 0.55
		"wood": m.normal_enabled = true; m.normal_texture = load(T + "brown_planks_05_nor_gl_1k.jpg"); m.albedo_texture = load(T + "brown_planks_05_diff_1k.jpg"); m.albedo_color = Color(1.35, 1.65, 2.1); m.uv1_scale = Vector3(0.28, 0.28, 1); m.roughness = 0.75
		"stone", "brick", "clay":
			var t := "castle_wall_slates" if name == "brick" else "clay_plaster"; var k: float = {"stone": 3.0, "brick": 2.2, "clay": 2.0}[name]
			m.albedo_texture = load(T + t + "_diff_1k.jpg"); m.normal_enabled = true; m.normal_texture = load(T + t + "_nor_gl_1k.jpg"); m.normal_scale = {"stone": 1.3, "brick": 1.5, "clay": 0.35}[name]
			m.uv1_triplanar = true; m.uv1_scale = Vector3(k, k, k); m.albedo_color = Color(1.3, 1.9, 2.4) if name == "brick" else Color(2.3, 3.4, 6.5); m.roughness = 0.9 if name != "clay" else 0.55
		"page": m.albedo_color = Color(0.58, 0.50, 0.36)
		"wax": m.emission_enabled = true; m.emission = Color(0.5, 0.25, 0.08); m.emission_energy_multiplier = 0.25
		"bottle": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = false; m.albedo_color = Color(0.55, 0.70, 0.55, 0.28); m.roughness = 0.06; m.metallic_specular = 0.9; m.rim_enabled = true; m.rim = 0.7
		"brew": m.vertex_color_use_as_albedo = false; m.albedo_color = Color(0.45, 0.28, 0.10); m.roughness = 0.12; m.metallic_specular = 0.7
		"coal": m.vertex_color_use_as_albedo = false; m.albedo_color = Color(0.05, 0.04, 0.04); m.emission_enabled = true; m.emission = Color(1.0, 0.25, 0.04); m.emission_energy_multiplier = 0.6
	_c["t_" + name] = m
	return m

static func dress(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, thing(str(mi.mesh.surface_get_material(i).resource_name)))

static func bark() -> Material:
	var m := StandardMaterial3D.new(); m.albedo_texture = load(T + "bark_diff_1k.jpg"); m.normal_enabled = true; m.normal_texture = load(T + "bark_nor_gl_1k.jpg"); m.normal_scale = 1.4
	m.vertex_color_use_as_albedo = true; m.roughness = 1.0; m.metallic_specular = 0.15; m.uv1_scale = Vector3(1, 0.16, 1); m.albedo_color = Color(1.25, 1.2, 1.15); return m
