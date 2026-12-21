extends "res://tests/controls.gd"

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var p = current_scene.get_node("Player")
	var blood = current_scene.get_node("Blood")
	var stains = blood.player_marks
	var skin = p.torso.material_override
	p.set_physics_process(false)
	p.rotation = Vector3.ZERO
	blood.player_stain_lifetime = 2
	blood.player_stain_limit = 4
	# Two real droplet sweeps against the chest and iron helmet.
	for h in [1.58,2.09]:
		var tint = blood.color if h<2 else blood.player_color
		blood.drops.append({"p":Vector3(0,h,-0.48),"v":Vector3.BACK*5,"size":0.12,"life":1.0,"color":tint})
	await settle(8)
	print("marks ",stains.marks)
	assert(stains.marks.size()==2 and stains.overlay.visible)
	assert(stains.marks.any(func(m): return m.shade.r>m.shade.g))
	assert(stains.marks.any(func(m): return m.shade.g>m.shade.r))
	var original: Vector3 = stains.marks[0].point
	var rig = p.rig
	var elbow: Vector3 = rig.skeleton.to_global(rig.skeleton.get_bone_global_pose(rig.ids.LowerR).origin)
	assert(stains.sample_drop(elbow+Vector3.FORWARD*0.23,elbow+Vector3.BACK*0.23,blood.color,0.08,2,4))
	var mark = stains.marks.back()
	assert(absf(mark.point.y-0.965)<0.15)
	grip(true)
	aim(p.get_node("Sword"),-1.15,2.2)
	await settle(20)
	var moved: Vector3 = rig.skeleton.to_global(rig.skeleton.get_bone_global_pose(rig.ids.LowerR).origin)
	assert(moved.distance_to(elbow)>0.2)
	assert(stains.marks[0].point==original and stains.overlay.skin==rig.skin.skin)
	assert(stains.overlay.get_node(stains.overlay.skeleton)==rig.skeleton)
	assert(p.torso.material_override==skin)
	await settle(80)
	assert(stains.material.get_shader_parameter("colors")[0].w<0.55)
	await settle(32)
	assert(stains.marks.is_empty() and not stains.overlay.visible)
	# Verify the same path from gameplay bursts, including pool recycling.
	blood.rng.seed = 52
	p.bite(6,Vector3(0,1.53,-0.39),Vector3.BACK)
	await settle(12)
	assert(stains.marks.size()==4 and stains.marks.all(func(m): return m.shade.r>m.shade.g))
	blood.burst(Vector3(0,1.57,-0.46),Vector3.BACK*15,true)
	await settle(12)
	assert(stains.marks.size()==4 and stains.marks.any(func(m): return m.shade.g>m.shade.r))
	print("PASS player_marks")
	quit()
