## A boulder lobbed by the giant: it arcs through the air to a marked spot and lands hard.
class_name Boulder
extends Node3D

var from := Vector2.ZERO
var to := Vector2.ZERO
var life := 1.0
var dmg := 15.0
var t := 0.0
var mark: MeshInstance3D
var rock: Decor
var mark_mat: StandardMaterial3D

static func launch(a: Vector2, b: Vector2, flight: float, damage: float) -> void:
	var o := Boulder.new()
	o.from = a; o.to = b; o.life = flight; o.dmg = damage
	Fx.root().add_child(o)
	# one of the boulders lying about the fortress, picked up and thrown: the same picture, so the same light
	var rock := Decor.new()
	o.add_child(rock)
	rock.setup(Vector2.ZERO, "forest_boulder", 0.0, randf() < 0.5, 0.0)
	rock.position.y = -0.5
	o.rock = rock
	o.mark = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(140, 140) * Fx.S
	o.mark.mesh = pm
	o.mark_mat = Mats.unlit(Color(0.8, 0.2, 0.1, 0.35), Fx.circle_tex()).duplicate()
	o.mark.material_override = o.mark_mat
	Fx.root().add_child(o.mark)
	o.mark.global_position = Fx.to3(b, Fx.layer("fx", 20))
	o.position = Fx.to3(a, 1.5)

## A lumpy, faceted boulder: a sphere with its vertices pushed about, flat-shaded and tinted per face.
static func _rock_mesh(seed_v: int) -> ArrayMesh:
	var sph := SphereMesh.new()
	sph.radius = 1.0; sph.height = 2.0; sph.radial_segments = 9; sph.rings = 6
	var arr := sph.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var rng := RandomNumberGenerator.new(); rng.seed = seed_v
	var memo := {}
	for i in verts.size():
		var key := Vector3i((verts[i] * 100.0).round())
		if not memo.has(key): memo[key] = rng.randf_range(0.72, 1.18)
		verts[i] = verts[i] * memo[key]
	arr[Mesh.ARRAY_VERTEX] = verts
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.generate_normals()
	var out := st.commit()
	return out

func _process(dt: float) -> void:
	t += dt
	if rock and rock.sprite: rock.sprite.rotation.z += 5.0 * dt   # tumbling as it flies
	var k := clampf(t / life, 0.0, 1.0)
	position = Fx.to3(from.lerp(to, k), 0.4 + (1.1 * (1.0 - k)) + sin(k * PI) * 3.2)
	mark_mat.albedo_color.a = 0.25 + 0.4 * k
	if k < 1.0: return
	var pl: Player = G.player
	if is_instance_valid(pl) and pl.pos.distance_to(to) < 70.0: pl.hurt(dmg, (pl.pos - to).normalized())
	Audio.sfx_at("hit", to, -4.0, 0.4)
	Fx.ring(to, Color(0.6, 0.55, 0.45, 0.8), 80.0, 0.4)
	Fx.shake(0.08 if not is_instance_valid(pl) else clampf(0.2 - pl.pos.distance_to(to) / 1500.0, 0.05, 0.2))
	mark.queue_free()
	queue_free()
