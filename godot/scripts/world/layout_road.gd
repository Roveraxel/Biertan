## A road in a layout scene: drag its point markers in the editor and the cobbled strip follows.
@tool
class_name LayoutRoad
extends Node3D

@export var width := 110.0      # map px (50 px = 1 m)
@export var cobble := true
var _sig := ""
var _mi: MeshInstance3D

func _process(_dt: float) -> void:
	if not Engine.is_editor_hint(): return
	var pts: Array[Vector3] = []
	for c in get_children():
		if c is Marker3D: pts.append(c.position)
	var sig := str(pts) + str(width)
	if sig == _sig: return
	_sig = sig
	set_meta("width", width); set_meta("cobble", cobble)
	if _mi == null:
		_mi = MeshInstance3D.new(); add_child(_mi)   # not owned: drawn fresh, never saved
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://textures/px_cobble_diff_1k.png") if cobble else null
		m.albedo_color = Color(0.85, 0.82, 0.76) if cobble else Color(0.55, 0.45, 0.32)
		m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mi.material_override = m
	if pts.size() < 2: _mi.mesh = null; return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.02 / 2.0
	for i in pts.size() - 1:
		var a := pts[i]; var b := pts[i + 1]
		var d := (b - a); d.y = 0
		if d.length() < 0.001: continue
		var n := Vector3(-d.z, 0, d.x).normalized() * hw
		var y := Vector3(0, 0.05, 0)
		var q := [a + n + y, a - n + y, b - n + y, b + n + y]
		st.add_vertex(q[0]); st.add_vertex(q[1]); st.add_vertex(q[2])
		st.add_vertex(q[0]); st.add_vertex(q[2]); st.add_vertex(q[3])
	st.generate_normals()
	_mi.mesh = st.commit()
