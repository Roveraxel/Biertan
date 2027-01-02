## The hunter's short curved sword, drawn for the screen, and the streak it leaves in the air.
class_name Sword
extends Node3D
var _trail: MeshInstance3D; var _im := ImmediateMesh.new(); var _pts: Array = []; var _on := false
const LONG := 0.70

static func _bend(t: float) -> Vector3: return Vector3(-0.075 * t * t + 0.02 * t, 0.07 + LONG * t, 0)
static func _tube(st: SurfaceTool, rings: Array, n: int) -> void:   # rings: [centre, half width along x, half width along z]
	for r in rings.size() - 1:
		for i in n:
			for q: Array in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r, i + 1]]:
				var a: float = TAU * q[1] / n; var g: Array = rings[q[0]]; st.add_vertex(g[0] + Vector3(cos(a) * g[1], 0, sin(a) * g[2]))
static func _piece(rings: Array, n: int, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1 if n < 6 else 0); _tube(st, rings, n); st.generate_normals(); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; return o
static func _mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = metal; m.roughness = rough; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m

func _ready() -> void:
	var b := []; for i in 15: var t := i / 14.0; b.append([_bend(t), 0.0175 * (1.0 + 0.25 * smoothstep(0.5, 0.8, t)) * (1.0 - smoothstep(0.84, 1.0, t)) + 0.0008, 0.0030 * (1.0 - 0.6 * t)])
	var steel := _mat(Color(0.62, 0.64, 0.66), 0.85, 0.30); steel.emission_enabled = true; steel.emission = Color(0.10, 0.12, 0.15); add_child(_piece(b, 4, steel))
	add_child(_piece([[Vector3(0, -0.055, 0), 0.0, 0.0], [Vector3(0.006, -0.050, 0), 0.020, 0.016], [Vector3(0.004, -0.035, 0), 0.017, 0.013], [Vector3(0, 0.0, 0), 0.0155, 0.012], [Vector3(0, 0.055, 0), 0.0135, 0.011]], 10, _mat(Color(0.13, 0.075, 0.045), 0.0, 0.7)))
	add_child(_piece([[Vector3(0, 0.054, 0), 0.0, 0.0], [Vector3(0, 0.055, 0), 0.052, 0.012], [Vector3(0, 0.066, 0), 0.050, 0.011], [Vector3(0, 0.067, 0), 0.0, 0.0]], 12, _mat(Color(0.42, 0.30, 0.14), 0.8, 0.45)))
	_trail = MeshInstance3D.new(); _trail.mesh = _im; _trail.top_level = true; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true; _trail.material_override = m; _trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_trail)

static func sheath() -> Node3D:
	var n := Node3D.new(); var b := []; for i in 13: var t := i / 12.0; b.append([_bend(t) - Vector3(0, 0.03, 0), 0.027 * (1.0 - 0.25 * t) * (1.0 if i < 12 else 0.3), 0.012 * (1.0 if i < 12 else 0.3)])
	n.add_child(_piece(b, 10, _mat(Color(0.085, 0.050, 0.032), 0.0, 0.6))); return n

func swing(on: bool) -> void: _on = on
func tip() -> Vector3: return global_transform * _bend(0.97)
func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec(); if _on and visible: _pts.append([global_transform * _bend(0.97), global_transform * _bend(0.35), now])
	while not _pts.is_empty() and now - _pts[0][2] > 130: _pts.pop_front()
	_im.clear_surfaces(); if _pts.size() < 3: return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _pts.size(): var a := 0.16 * pow(float(i) / _pts.size(), 1.6); _im.surface_set_color(Color(0.75, 0.82, 1.0, a)); _im.surface_add_vertex(_pts[i][0]); _im.surface_set_color(Color(0.75, 0.82, 1.0, 0.0)); _im.surface_add_vertex(_pts[i][1])
	_im.surface_end()
