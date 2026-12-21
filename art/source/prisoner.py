"""Generate the captive in meters. Run with Blender --background --factory-startup."""
from pathlib import Path
from math import sin, cos, tau
import random
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
random.seed(13)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0

# Design in Godot coordinates, convert to Blender's Z-up frame at authoring time.
def xyz(v):
    x, y, z = v
    return (x, -z, y)

def material(name, rgb, metal=0, rough=.78):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes.get("Principled BSDF")
    color = [((c / 255 + .055) / 1.055) ** 2.4 for c in bytes.fromhex(rgb)] + [1]
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    m.diffuse_color = color
    return m

skin = material("Ochre skin", "b77958")
rag = material("Sackcloth", "654438")
seam = material("Worn weave", "885a40")
hide = material("Rawhide", "392a27")
iron = material("Hammered iron", "52565b", .59, .55)
pitted = material("Cold scale", "333941", .45)
edge = material("Worn edges", "92918a", .66, .41)
rust = material("Rust", "784d35", .37)
stud = material("Tarnished brass", "b38447", .59)
dark = material("Apertures", "110e12")

arm = bpy.data.armatures.new("Captive rig")
rig = bpy.data.objects.new("Prisoner", arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')

def bone(name, start, end, parent=None):
    b = arm.edit_bones.new(name)
    b.head, b.tail = xyz(start), xyz(end)
    if parent:
        b.parent = arm.edit_bones[parent]

bone("Pelvis", (0,.90,0), (0,1.07,0))
bone("Spine", (0,1.07,0), (0,1.31,0), "Pelvis")
bone("Chest", (0,1.31,0), (0,1.54,0), "Spine")
bone("Helm", (0,1.54,0), (0,1.88,0), "Chest")
for side, sign in [('L',-1), ('R',1)]:
    x = sign*.122
    bone("Thigh"+side, (x,.915,0), (x,.50,-.023), "Pelvis")
    bone("Shin"+side, (x,.50,-.023), (x,.09,0), "Thigh"+side)
    bone("Foot"+side, (x,.09,0), (x,.055,-.19), "Shin"+side)
    x = sign*.29
    bone("Upper"+side, (x,1.395,0), (x,.965,0), "Chest")
    bone("Lower"+side, (x,.965,0), (x,.535,0), "Upper"+side)
    bone("Grip"+side, (x,.535,0), (x,.44,0), "Lower"+side)
bpy.ops.object.mode_set(mode='OBJECT')

class Model:
    def __init__(self):
        self.v, self.w, self.faces, self.mats = [], [], [], []

    def vert(self, point, weight):
        self.v.append(Vector(point))
        self.w.append({weight:1} if isinstance(weight,str) else weight)
        return len(self.v)-1

    def face(self, verts, mat):
        self.faces.append(verts)
        self.mats.append(mat)

    def lathe(self, x, profiles, mat, n=12, modify=None):
        rings = []
        for row, (h,w,d,z,weight) in enumerate(profiles):
            ring = []
            for i in range(n):
                a = tau*i/n
                p = Vector((x+w*sin(a),h,z-d*cos(a)))
                if modify:
                    modify(p,row,i,a)
                ring.append(self.vert(p,weight))
            if rings:
                prev = rings[-1]
                for j in range(n):
                    k = (j+1)%n
                    self.face((prev[j],ring[j],ring[k],prev[k]),
                              mat(row,j) if callable(mat) else mat)
            rings.append(ring)
        for i in [0,-1]:
            self.face(rings[i] if i==0 else rings[i][::-1], mat(1,0) if callable(mat) else mat)

    def bulb(self, x,y,z,w,h,d,weight,mat,n=8):
        self.lathe(x,[(y+h*t,w*f,d*f,z,weight) for t,f in
                      [(-1,.28),(-.49,.88),(.22,1),(.78,.69),(1,.21)]],mat,n)

    def export(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([xyz(v) for v in self.v],[],self.faces)
        mats = list(dict.fromkeys(self.mats))
        for m in mats:
            mesh.materials.append(m)
        for face,m in zip(mesh.polygons,self.mats):
            face.material_index = mats.index(m)
            face.use_smooth = False
        mesh.update()
        obj = bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent = rig
        for b in arm.bones:
            group = obj.vertex_groups.new(name=b.name)
            for i,weights in enumerate(self.w):
                if b.name in weights:
                    group.add([i],weights[b.name],'REPLACE')
        obj.modifiers.new("Skin",'ARMATURE').object = rig
        mesh.calc_loop_triangles()
        print(name, len(mesh.loop_triangles), "triangles")
        return obj

def blend(a,b,t):
    return {a:1-t,b:t}

flesh, kit = Model(), Model()
hip, spine, chest, helmet = "Pelvis","Spine","Chest","Helm"
# Rib cage, trapezius and an asymmetric muscle plane along the sternum.
def torso(p,row,i,a):
    if 1 <= row <= 7:
        factor = .04 if row == 1 else .12
        p.x *= 1+factor
        p.z *= 1+factor*.8
    if row in [4,5,6] and cos(a)>.5:
        p.z -= (.016 if i else -.007)
    if row==6:
        p.y += .026*abs(sin(a))
    if row in [3,4,5] and cos(a)<-.7:
        p.z += .015 if i!=8 else -.012

flesh.lathe(0,[
    (.85,.18,.13,0,hip),(.97,.187,.135,.004,hip),
    (1.065,.17,.125,.003,blend(hip,spine,.6)),(1.17,.185,.13,0,spine),
    (1.272,.218,.147,0,blend(spine,chest,.6)),(1.305,.235,.157,-.004,chest),
    (1.402,.258,.144,0,chest),(1.466,.214,.107,.012,chest),
    (1.506,.115,.10,.01,chest),(1.57,.091,.092,0,blend(chest,helmet,.6)),
    (1.68,.10,.10,-.01,helmet)],skin,16,torso)

for side,sign in [('L',-1),('R',1)]:
    x = .29*sign
    u,l,g = "Upper"+side,"Lower"+side,"Grip"+side
    # Continuous upper and lower arm, with blended rings at elbow and wrist.
    flesh.lathe(x,[
        (.56,.051,.049,0,g),(.63,.049,.052,0,blend(l,g,.35)),
        (.714,.061,.065,0,l),(.835,.082,.084,-.007,l),(.914,.072,.068,0,l),
        (.962,.067,.071,.009,blend(u,l,.5)),(1.026,.066,.07,0,u),
        (1.145,.087,.097,-.009,u),(1.265,.083,.092,.003,u),
        (1.338,.111,.121,0,u),(1.411,.119,.125,0,blend(u,chest,.2)),
        (1.468,.091,.099,0,blend(u,chest,.42)),(1.493,.049,.06,0,blend(u,chest,.52))],skin,10)
    flesh.bulb(x,.542,.012,.069,.096,.072,g,skin)
    for j in range(4):
        flesh.bulb(x,.485+j*.034,-.039,.062,.022,.045,g,skin,6)
    flesh.bulb(x-sign*.05,.56,-.032,.029,.053,.038,g,skin,6)
    kit.lathe(x,[(.633,.06,.06,0,l),(.65,.064,.065,0,l),(.702,.07,.071,0,l),
                 (.714,.065,.067,0,l)],lambda row,i: iron if row==2 else edge,10)
    kit.bulb(x+sign*.064,.672,0,.017,.018,.018,l,stud,6)
    # Knees, calf taper, arches and toes.
    x = .122*sign
    t,s,f = "Thigh"+side,"Shin"+side,"Foot"+side
    flesh.lathe(x,[(.064,.049,.05,.005,f),(.146,.048,.051,.01,blend(s,f,.25)),
        (.245,.061,.065,.022,s),(.357,.083,.089,.021,s),(.45,.068,.071,-.018,s),
        (.505,.078,.084,-.026,blend(s,t,.5)),(.57,.086,.091,-.019,t),
        (.743,.105,.12,0,t),(.9,.101,.124,0,t)],skin,10)
    flesh.lathe(x,[(.008,.07,.13,-.054,f),(.048,.075,.139,-.06,f),
        (.086,.062,.105,-.028,f),(.123,.045,.053,0,f)],skin,10)
    for j in range(5):
        flesh.bulb(x+sign*(j-2)*.027,.031,-.188+.008*j,.017,.022,.045-.003*j,f,skin,6)
    tears = [random.uniform(-.058,.03) for _ in range(14)]
    def hem(p,row,i,a):
        if row<2:
            p.y += tears[i]*(1 if row==0 else .83)
            p.z += .011*cos(a*6)
    kit.lathe(x,[(.561,.112,.128,-.02,t),(.596,.111,.13,-.02,t),
        (.714,.119,.145,0,t),(.828,.127,.156,.004,blend(t,hip,.25)),
        (.923,.111,.146,0,blend(t,hip,.84))],
        lambda r,i: seam if r==1 or i==10 else hide if i in (3,9) else rag,14,hem)

kit.lathe(0,[(.82,.229,.16,0,hip),(.91,.217,.168,0,hip),(.989,.195,.15,0,hip),
             (1.012,.19,.148,0,hip)],rag,16)
kit.lathe(0,[(.929,.219,.173,0,hip),(.945,.218,.17,0,hip),(.992,.206,.159,0,hip),
             (1.001,.201,.154,0,hip)],lambda r,i: hide if r==2 else seam,16)
kit.bulb(.037,.965,-.163,.055,.042,.014,hip,stud)
kit.bulb(.037,.965,-.174,.034,.025,.009,hip,hide)

# Blackened, closed executioner's helm with a heavy flared skirt.
def metal(row,i):
    return pitted if (i*13+row*7)%11<2 else iron
def ridge(p,row,i,a):
    if i==0:
        p.z -= .022
        if row==0:
            p.y -= .03
kit.lathe(0,[(1.545,.161,.17,-.015,helmet),(1.598,.143,.157,-.019,helmet),
   (1.71,.159,.177,-.018,helmet),(1.82,.15,.155,-.012,helmet),
   (1.882,.117,.122,-.008,helmet),(1.925,.061,.072,0,helmet),
   (1.939,.016,.026,0,helmet)],metal,16,ridge)
for y,w,d,z in [(1.555,.168,.183,-.013),(1.793,.166,.191,-.015)]:
    kit.lathe(0,[(y-.013,w,d,z,helmet),(y+.006,w,d,z,helmet),
                 (y+.017,w-.009,d-.01,z,helmet)],lambda r,i: edge if r==2 else pitted,16,ridge)
    for i in range(12):
        a = tau*(i+.5)/12
        kit.bulb(w*sin(a),y,z-d*cos(a),.009,.009,.009,helmet,stud,5)

def plate(points,m):
    kit.face([kit.vert(p,helmet) for p in points],m)
for sign in (-1,1):
    for j in range(3):
        x = sign*(.036+.027*j)
        z = -.225+.53*abs(x)
        plate([(x-.007,1.60,z-.003*sign),(x-.007,1.695,z-.003*sign),
               (x+.007,1.701,z+.003*sign),(x+.007,1.614,z+.003*sign)],dark)
    # Recessed angular eye slot and projecting steel brow.
    for y,h,depth,m in [(1.733,.041,.0,dark),(1.773,.011,.009,edge)]:
        for j in range(4):
            def eye(k,dy):
                a = .085+.25*k
                return (sign*.174*sin(a),y+dy-.022*cos(a),-.029-.197*cos(a)-depth)
            plate([eye(j,0),eye(j+1,0),eye(j+1,h),eye(j,h)],m)
for y,w,d in [(1.59,.013,.21),(1.73,.018,.229),(1.81,.019,.221),(1.90,.014,.135)]:
    kit.bulb(0,y,-d,w,.012,.013,helmet,stud,6)
for y,z,h,d in [(1.55,-.211,1.72,-.23),(1.72,-.23,1.81,-.226),(1.81,-.226,1.902,-.131),(1.902,-.131,1.944,0)]:
    plate([(-.014,y,z),(.014,y,z),(.014,h,d),(-.014,h,d)],iron)
# Two-sided details, regardless of side of the mirrored helmet.
for m in [dark,edge,iron]:
    m.use_backface_culling = False

# Paint a packed diffuse map. Front and back use separate halves. Side
# faces outside the marked area share a plain swatch, with no extra mesh.
size = 512
base = [c/255 for c in bytes.fromhex("b77958")]+[1.0]
ink = [c/255 for c in bytes.fromhex("913f40")]+[1.0]
pixels = base*(size*size)

def uv(x,y,back):
    return (.5+x, (y-1.0)*.88 + (.5 if back else 0))

def wound(start,end,back=False):
    for step in range(257):
        t = step/256
        x = start[0]+(end[0]-start[0])*t
        y = start[1]+(end[1]-start[1])*t + .002*sin(t*16)
        u,v = uv(x,y,back)
        width = .4+2.3*sin(t*3.14159)**.6
        for row in range(int(v*size)-3,int(v*size)+4):
            for col in range(int(u*size)-3,int(u*size)+4):
                if (col+.5-u*size)**2+(row+.5-v*size)**2<width**2:
                    index = (row*size+col)*4
                    pixels[index:index+4] = ink

wound((-.181,1.418),(.09,1.229))
wound((-.157,1.38),(-.022,1.274))
wound((.072,1.119),(.156,1.198))
wound((-.17,1.17),(.162,1.443),True)
wound((-.136,1.152),(.054,1.307),True)
wound((-.185,1.41),(-.084,1.32),True)
for side in [-1,1]:
    wound((side*.245,1.29),(side*.354,1.18))
    wound((side*.239,1.175),(side*.346,1.281),True)
body = flesh.export("Flesh")
mesh = body.data
layer = mesh.uv_layers.new(name="Skin")
for poly in mesh.polygons:
    for corner in poly.loop_indices:
        x,y,z = flesh.v[mesh.loops[corner].vertex_index]
        layer.data[corner].uv = uv(x,y,poly.normal.y>0) if (
            abs(poly.normal.y)>.22 and 1.055<poly.center.z<1.46) else (.02,.02)
paint = bpy.data.images.new("Healed scars",width=size,height=size)
paint.pixels.foreach_set(pixels)
paint.update()
paint.pack()
node = skin.node_tree.nodes.new("ShaderNodeTexImage")
node.image = paint
node.location = (-450,300)
skin.node_tree.links.new(node.outputs["Color"],skin.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])
kit.export("Raiment")
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"art/source/prisoner.blend"))
bpy.ops.export_scene.gltf(filepath=str(ROOT/"art/characters/prisoner.glb"),
    export_format='GLB',export_animations=False,export_yup=True,export_skins=True)
