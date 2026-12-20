extends RefCounted

# A faceted stone can share its triangles with the static terrain collider.
var offset := Vector3.ZERO
var surface := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func _init(number: int):
	rng.seed = number
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, outside: Vector3):
	var n := (c-a).cross(b-a).normalized()
	if n.is_zero_approx():
		return
	var flip := n.dot(outside)<0
	surface.set_normal(-n if flip else n)
	surface.set_color(color.srgb_to_linear())
	surface.add_vertex(offset+a)
	surface.add_vertex(offset+(c if flip else b))
	surface.add_vertex(offset+(b if flip else c))

func slab(ring: Array, bottom: float, height: float, color: Color, bevel := 0.06):
	var corners := []
	var center := Vector3.ZERO
	for point in ring:
		center += Vector3(point.x,height,point.y)/ring.size()
	for point in ring:
		var top := Vector3(point.x,height,point.y)
		corners.append([Vector3(point.x,bottom,point.y),top-Vector3.UP*bevel,top.move_toward(center,bevel)])
	for j in ring.size():
		var a = corners[j]
		var b = corners[(j+1)%ring.size()]
		var side: Vector3 = (a[2]+b[2])/2-center
		var rock := color.darkened(rng.randf_range(0.18,0.42))
		tri(a[0],a[1],b[1],rock,side)
		tri(b[1],b[0],a[0],rock.lightened(0.05),side)
		tri(a[1],a[2],b[2],color.lightened(0.12),side)
		tri(b[1],b[2],a[1],color,side)
		tri(center,a[2],b[2],color.darkened(rng.randf_range(0,0.085)),Vector3.UP)
		tri(Vector3(center.x,bottom,center.z),a[0],b[0],rock,Vector3.DOWN)

func crag(height: float, size: float, color: Color, spike := false):
	var n := rng.randi_range(6,9)
	var angles := []
	for j in n:
		var angle := TAU*(j+rng.randf_range(-0.18,0.18))/n
		angles.append(Vector3(cos(angle),0,sin(angle))*rng.randf_range(0.76,1.09))
	var offset := Vector3(rng.randf_range(-0.28,0.28),0,rng.randf_range(-0.28,0.28))
	var prev := []
	for k in 4:
		var row := []
		var width: float = [1.0,0.71,0.22,0.032][k] if spike else [1.0,1.04,0.84,0.56][k]
		for axis in angles:
			var y: float = [-0.1,0.21,0.8,1.0][k]+rng.randf_range(-0.08,0.08)
			row.append((axis*width+offset*y)*size+Vector3.UP*y*height)
		for i in n:
			var j := (i+1)%n
			var hue := color.darkened(rng.randf_range(0.04,0.27))
			if k>0:
				var face: Vector3 = angles[i]+angles[j]
				tri(prev[i],prev[j],row[j],hue,face)
				tri(prev[i],row[i],row[j],hue.lightened(0.055),face)
			if k==3:
				tri(row[i],row[j],offset*size+Vector3.UP*height*1.03,color,Vector3.UP)
		prev = row

func mesh() -> ArrayMesh:
	return surface.commit()
