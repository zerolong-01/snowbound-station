extends RefCounted
const Landscape=preload("res://scripts/landscape.gd")

# Original stylized alpine art. All geometry and surface patterns are authored here.
static func lighting(w) -> void:
 var holder=WorldEnvironment.new()
 var env=Environment.new()
 var sky=Sky.new()
 var sky_mat=ProceduralSkyMaterial.new()
 sky_mat.sky_top_color=Color("78bde7")
 sky_mat.sky_horizon_color=Color("dbf1f3")
 sky_mat.ground_bottom_color=Color("8caaa9")
 sky_mat.ground_horizon_color=Color("edf5e9")
 sky_mat.sky_curve=0.16
 sky_mat.sun_angle_max=1.6
 sky_mat.sun_curve=0.12
 sky.sky_material=sky_mat
 env.background_mode=Environment.BG_SKY
 env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.ambient_light_energy=0.82
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=.88
 env.fog_enabled=true
 env.fog_light_color=Color("d8edf1")
 env.fog_light_energy=0.65
 env.fog_density=0.0018
 env.fog_sky_affect=0.18
 env.ssao_enabled=true
 env.ssao_radius=1.1
 env.ssao_intensity=1.08
 env.ssao_power=1.25
 env.ssil_enabled=true
 env.ssil_intensity=0.35
 env.glow_enabled=true
 env.glow_intensity=0.23
 env.glow_bloom=0.02
 env.glow_hdr_threshold=1.5
 holder.environment=env
 w.environment=env
 w.add_child(holder)
 w.sun=DirectionalLight3D.new()
 w.sun.light_color=Color("fff0ce")
 w.sun.light_energy=1.28
 w.sun.rotation_degrees=Vector3(-42,-32,0)
 w.sun.shadow_enabled=true
 w.sun.directional_shadow_max_distance=110
 w.sun.shadow_bias=0.025
 w.sun.light_angular_distance=1.5
 w.add_child(w.sun)

static func sphere(w,at: Vector3,scale: Vector3,color: String,parent: Node3D) -> MeshInstance3D:
 var m=MeshInstance3D.new()
 var shape=SphereMesh.new()
 shape.radius=1.0;shape.height=2.0;shape.radial_segments=24;shape.rings=14
 m.mesh=shape;m.material_override=w.material(color);m.position=at;m.scale=scale
 parent.add_child(m)
 return m

static func rod(w,a: Vector3,b: Vector3,radius: float,color: String,parent: Node3D) -> MeshInstance3D:
 var piece=w.cylinder((a+b)*0.5,radius,a.distance_to(b),color,parent)
 piece.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
 return piece

static func ring(w,at: Vector3,inner: float,outer: float,color: String,parent: Node3D) -> MeshInstance3D:
 var m=MeshInstance3D.new()
 var t=TorusMesh.new()
 t.inner_radius=inner;t.outer_radius=outer;t.rings=40;t.ring_segments=10
 m.mesh=t;m.material_override=w.material(color);m.position=at
 parent.add_child(m)
 return m

static func mesh_node(parent: Node3D,vertices: PackedVector3Array,normals: PackedVector3Array,mat: Material,colors=PackedColorArray()) -> MeshInstance3D:
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals
 if not colors.is_empty():arrays[Mesh.ARRAY_COLOR]=colors
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var n=MeshInstance3D.new()
 n.mesh=mesh;n.material_override=mat
 parent.add_child(n)
 return n

static func triangle(v: PackedVector3Array,n: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3) -> void:
 var normal=-(b-a).cross(c-a).normalized()
 for point in [a,b,c]:v.append(point);n.append(normal)

static func terrain_height(x: float,z: float) -> float:
 return Landscape.height(x,z)

static func landscape(w) -> void:
 Landscape.build(w)

static func curved_roof(w,parent: Node3D,center: Vector3,length: float,width: float,color: String) -> void:
 var v=PackedVector3Array();var n=PackedVector3Array()
 for j in range(20):
  var points=[]
  for item in [Vector2(-length/2,float(j)/20),Vector2(length/2,float(j)/20),Vector2(length/2,float(j+1)/20),Vector2(-length/2,float(j+1)/20)]:
   var z=(item.y-.5)*width
   points.append(center+Vector3(item.x,.30*(1-pow(z/(width*.5),2)),z))
  for index in [0,1,2,0,2,3]:
   var p: Vector3=points[index]
   v.append(p);n.append(Vector3(0,1,(p.z-center.z)*.6/pow(width*.5,2)).normalized())
 mesh_node(parent,v,n,w.material(color))
 for side in [-1,1]:w.box(center+Vector3(0,-.03,side*width*.5),Vector3(length,.16,.12),color,parent)

static func station_details(w) -> void:
 # Gabled timber end walls, standing seams, fascia and visible eaves.
 for x in [-17.02,1.02]:
  var v=PackedVector3Array();var n=PackedVector3Array()
  var a=Vector3(x,5.15,-15);var b=Vector3(x,5.15,-7);var c=Vector3(x,7.25,-11)
  if x<0:triangle(v,n,a,c,b)
  else:triangle(v,n,a,b,c)
  mesh_node(w,v,n,w.material("50787a"))
  rod(w,Vector3(x,5.1,-15.65),Vector3(x,7.55,-11),.095,"d3c6a6",w)
  rod(w,Vector3(x,7.55,-11),Vector3(x,5.1,-6.35),.095,"d3c6a6",w)
 for x in range(-17,2):
  for side in [-1,1]:
   var seam=w.box(Vector3(x,6.22,-11+side*2.38),Vector3(.045,.035,5.4),"c49b6a")
   seam.rotation.x=side*.48
 # A raised, stone foundation and timber pilasters give the wall a believable scale.
 for row in range(2):
  for index in range(18):
   var x=-16.5+index+(.5 if row==1 else 0)
   w.box(Vector3(x,.32+row*.25,-6.94),Vector3(.96,.22,.22),"889ca5")
 for x in [-16.6,-12.7,-8.8,-4.9,.6]:
  w.box(Vector3(x,2.7,-6.85),Vector3(.14,4.9,.18),"d3c6a6")
 for x in [-14.3,-10.9,-3.5]:
  for side in [-1,1]:
   w.box(Vector3(x+side*.98,2.65,-6.60),Vector3(.1,2.35,.12),"e0d9bd")
  # A slim reflection stroke makes the glass read without a transparent sorting layer.
  var streak=w.box(Vector3(x-.5,2.95,-6.655),Vector3(.12,1.0,.018),"adc6c8")
  streak.rotation.z=-.28
  w.box(Vector3(x,1.55,-6.63),Vector3(2.1,.16,.5),"eff5f3")
 for i in range(3):w.box(Vector3(-7.15,.11+i*.09,-5.95-i*.22),Vector3(2.35,.2,.85),"889ca5")
 # Icicles beneath the porch, deliberately irregular rather than a repeating trim.
 for i in range(24):
  var x=-17.1+i*.82
  var h=.12+.26*(.5+.5*sin(i*2.78))
  var ice=w.cylinder(Vector3(x,4.65-h*.5,-2.92),.035,h,"adc6c8",w,0)
  ice.rotation.x=PI
 # Recessed warm porch fixtures with actual light falloff.
 for x in [-15,-7,-.5]:
  w.box(Vector3(x,4.25,-6.4),Vector3(.45,.16,.3),"273b46")
  w.box(Vector3(x,4.17,-6.4),Vector3(.33,.045,.21),"ffcf80",w,true)
  var light=OmniLight3D.new()
  light.position=Vector3(x,4.0,-6.05);light.light_color=Color("ffd293");light.light_energy=.65;light.omni_range=4
  w.add_child(light)
 # Hand-painted station identity as physical plates, not floating HUD labels.
 w.box(Vector3(2.6,2.25,-5),Vector3(1.3,1.4,.14),"244e59")
 w.sign_text("07",Vector3(2.6,2.32,-4.90),60,Color("e8d3a1"))
 w.sign_text("설원선",Vector3(2.6,1.87,-4.9),18,Color("d3dfdf"))

static func train_details(w) -> void:
 var p=w.train
 curved_roof(w,p,Vector3(-9.1,4.32,0),8.8,3.45,"eff5f3")
 curved_roof(w,p,Vector3(-.7,4.25,0),5.4,3.35,"eff5f3")
 for side in [-1,1]:
  for x in [-12,-10,-8,-6]:
   w.box(Vector3(x,3.12,side*1.57),Vector3(1.47,1.42,.075),"d3c6a6",p)
   w.box(Vector3(x,3.13,side*1.62),Vector3(1.22,1.17,.045),"91b5bd",p)
   w.box(Vector3(x,3.13,side*1.65),Vector3(.055,1.2,.035),"d3c6a6",p)
   w.box(Vector3(x,2.48,side*1.62),Vector3(1.55,.08,.13),"c49b6a",p)
  for x in [-2.2,-.5,1.1]:
   for dx in [-.62,.62]:w.box(Vector3(x+dx,3.15,side*1.5),Vector3(.07,1.15,.08),"d3c6a6",p)
  # Bolted panels, handrail stanchions and a visible undercarriage.
  for x in range(-13,4):
   for y in [1.6,2.6]:sphere(w,Vector3(x,y,side*1.52),Vector3(.035,.035,.018),"c49b6a",p)
  for x in [-2.8,-1.3,.4,1.8]:rod(w,Vector3(x,1.45,side*1.5),Vector3(x,1.9,side*1.5),.035,"c49b6a",p)
  rod(w,Vector3(-2.8,1.9,side*1.5),Vector3(2.2,1.9,side*1.5),.045,"c49b6a",p)
  for x in [-2.3,.6,2.8]:
   var tire=ring(w,Vector3(x,.8,side*1.7),.48,.67,"273b46",p)
   tire.rotation.x=PI/2
   for spoke in range(10):
    var angle=spoke*TAU/10
    rod(w,Vector3(x,.8,side*1.73),Vector3(x+cos(angle)*.5,.8+sin(angle)*.5,side*1.73),.035,"c49b6a",p)
   sphere(w,Vector3(x,.8,side*1.76),Vector3(.14,.14,.08),"687781",p)
  rod(w,Vector3(-2.3,.8,side*1.85),Vector3(2.8,.8,side*1.85),.065,"c1cbd0",p)
  for x in [-11.8,-6.5]:
   w.box(Vector3(x,.9,side*1.6),Vector3(1.4,.25,.26),"273b46",p)
   for dx in [-.45,.45]:
    for j in range(4):w.cylinder(Vector3(x+dx,.9+j*.065,side*1.66),.13,.035,"687781",p)
 # Smokebox door, brass trim, bolts and a warm glass headlamp.
 var door=ring(w,Vector3(3.86,2.2,0),.77,.9,"c49b6a",p);door.rotation.z=PI/2
 for i in range(16):
  var a=i*TAU/16
  sphere(w,Vector3(3.93,2.2+cos(a)*.8,sin(a)*.8),Vector3(.04,.055,.055),"c1cbd0",p)
 rod(w,Vector3(3.95,1.98,0),Vector3(3.95,2.42,0),.04,"687781",p)
 rod(w,Vector3(3.95,2.2,-.22),Vector3(3.95,2.2,.22),.04,"687781",p)
 var lamp=w.cylinder(Vector3(3.94,3.14,0),.25,.3,"c49b6a",p);lamp.rotation.z=PI/2
 var lens=w.cylinder(Vector3(4.11,3.14,0),.19,.04,"ffe2a4",p);lens.rotation.z=PI/2;lens.material_override=w.material("ffe2a4",true)
 w.sign_text("설 원 선  07",Vector3(-9.2,1.94,1.58),25,Color("e5c98e"),p)
 # Replace hard sphere smoke with soft camera-facing steam puffs.
 var puff=QuadMesh.new();puff.size=Vector2.ONE
 w.steam.mesh=puff;w.steam.amount=36;w.steam.scale_amount_min=.35;w.steam.scale_amount_max=.9
 w.steam.material_override=soft_particle_material(Color("c7d5df"),.20)
 w.steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func workshop_details(w) -> void:
 # Riveted enamel panels, louvres, control dial and a rounded steel loading hopper.
 for side in [-1,1]:
  for z in [-3.7,-2.35]:
   for y in [.55,1.55]:sphere(w,Vector3(9+side*1.28,y,z),Vector3(.035,.045,.045),"687781",w)
  for j in range(7):w.box(Vector3(9+side*1.27,.8+j*.095,-3.25),Vector3(.035,.04,.65),"273b46")
 w.box(Vector3(9,1.12,-1.61),Vector3(1.96,1.1,.12),"273b46")
 w.box(Vector3(9,1.12,-1.52),Vector3(1.7,.84,.045),"ffa94f",w,true)
 for x in range(8,11):w.box(Vector3(x*.48+4.5,1.12,-1.46),Vector3(.055,.88,.06),"344650")
 for dx in [-.94,.94]:w.box(Vector3(9+dx,1.12,-1.43),Vector3(.085,1.04,.075),"c49b6a")
 w.box(Vector3(9,1.66,-1.4),Vector3(2.0,.08,.06),"c49b6a")
 w.box(Vector3(9,.58,-1.4),Vector3(2.0,.08,.06),"c49b6a")
 w.box(Vector3(9.82,1.74,-1.57),Vector3(.45,.28,.16),"273b46")
 var knob=w.cylinder(Vector3(9.82,1.74,-1.45),.085,.06,"d5ad6c");knob.rotation.x=PI/2
 # Large intake funnel remains visually distinct from the orange furnace.
 w.cylinder(Vector3(9,2.25,-3),.57,.5,"687781",w,.95)
 w.cylinder(Vector3(9,2.51,-3),.84,.025,"273b46")
 for x in [13.1,14.1,14.8]:
  w.box(Vector3(x,1.57,-3.6),Vector3(.62,.04,.36),"d3c6a6")
 for j in range(3):
  w.box(Vector3(14.7,1.62+j*.1,-4),Vector3(.45,.08,.34),"a73c32")
 # A caged work lamp and a suspended cable over the repair bench.
 rod(w,Vector3(15.7,1.4,-4),Vector3(15.7,3.8,-4),.045,"344650",w)
 rod(w,Vector3(15.7,3.8,-4),Vector3(14.4,3.8,-4),.045,"344650",w)
 w.box(Vector3(14.4,3.62,-4),Vector3(.48,.12,.55),"273b46")
 w.box(Vector3(14.4,3.54,-4),Vector3(.35,.045,.4),"ffdc99",w,true)
 var light=OmniLight3D.new();light.position=Vector3(14.4,3.3,-3.9);light.light_color=Color("ffcf8d");light.light_energy=1.2;light.omni_range=4
 w.add_child(light)

static func mechanic(w) -> void:
 w.npc=Node3D.new();w.npc.position=Vector3(14,.18,-1.8);w.add_child(w.npc)
 var p=w.npc
 for side in [-1,1]:
  sphere(w,Vector3(side*.17,.16,.075),Vector3(.15,.15,.26),"273b46",p)
  w.capsule(Vector3(side*.17,.49,0),.125,.65,"4c6874",p)
 sphere(w,Vector3(0,1.05,0),Vector3(.37,.51,.27),"c79a53",p)
 w.cylinder(Vector3(0,.78,0),.34,.12,"273b46",p)
 for side in [-1,1]:
  var arm=w.capsule(Vector3(side*.43,1.04,0),.135,.73,"be8c46",p);arm.rotation.z=-side*.15
  sphere(w,Vector3(side*.47,.72,.06),Vector3(.13,.17,.12),"405f6c",p)
  w.box(Vector3(side*.18,1.02,.235),Vector3(.23,.18,.045),"be8c46",p)
 sphere(w,Vector3(0,1.69,0),Vector3(.285,.31,.26),"e4ba98",p)
 for side in [-1,1]:
  sphere(w,Vector3(side*.27,1.68,0),Vector3(.07,.10,.08),"e4ba98",p)
  sphere(w,Vector3(side*.105,1.74,.237),Vector3(.035,.045,.018),"273b46",p)
  w.box(Vector3(side*.105,1.80,.24),Vector3(.09,.018,.025),"846f5f",p).rotation.z=-side*.12
 sphere(w,Vector3(0,1.65,.263),Vector3(.055,.06,.06),"e4ba98",p)
 sphere(w,Vector3(0,1.57,.20),Vector3(.12,.10,.065),"846f5f",p)
 w.box(Vector3(0,1.60,.269),Vector3(.09,.015,.012),"d3c6a6",p)
 sphere(w,Vector3(0,1.97,0),Vector3(.305,.21,.285),"315766",p)
 w.cylinder(Vector3(0,1.91,0),.31,.10,"274957",p)
 w.box(Vector3(0,1.91,.21),Vector3(.57,.055,.32),"274957",p)
 for side in [-1,1]:
  sphere(w,Vector3(side*.13,1.99,.245),Vector3(.105,.075,.04),"c49b6a",p)
  sphere(w,Vector3(side*.13,1.99,.28),Vector3(.077,.052,.02),"91b5bd",p)
 w.cylinder(Vector3(0,1.43,0),.285,.15,"d9794b",p)
 w.box(Vector3(.15,1.22,.27),Vector3(.18,.48,.06),"d9794b",p)
 for y in [.95,1.16,1.34]:sphere(w,Vector3(0,y,.269),Vector3(.025,.025,.02),"c49b6a",p)
 # Animate/rotate the character as one object; combine its fixed parts once.
 batch_static(p,[])

static func soft_particle_material(color: Color,alpha: float) -> StandardMaterial3D:
 var image=Image.create(64,64,false,Image.FORMAT_RGBA8)
 for y in range(64):
  for x in range(64):
   var p=(Vector2(x,y)-Vector2(31.5,31.5))/31.5
   var a=pow(maxf(0,1-p.length_squared()),2)*alpha
   image.set_pixel(x,y,Color(color,a))
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=ImageTexture.create_from_image(image)
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
 mat.billboard_keep_scale=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 return mat

static func drone(w,p: Node3D) -> void:
 w.box(Vector3.ZERO,Vector3(.68,.28,.57),"d78045",p)
 sphere(w,Vector3(0,.10,0),Vector3(.33,.15,.27),"d78045",p)
 w.box(Vector3(0,.05,-.30),Vector3(.46,.15,.045),"273b46",p)
 for x in [-.12,.12]:sphere(w,Vector3(x,.05,-.33),Vector3(.035,.025,.018),"ffdc99",p).material_override=w.material("ffdc99",true)
 w.cylinder(Vector3(0,-.22,0),.22,.20,"687781",p,.27)
 for x in [-.09,0,.09]:w.box(Vector3(x,-.32,0),Vector3(.025,.025,.33),"344650",p)
 for x in [-.52,.52]:
  for z in [-.43,.43]:
   rod(w,Vector3(x*.22,0,z*.22),Vector3(x,0,z),.045,"687781",p)
   ring(w,Vector3(x,.10,z),.23,.25,"344650",p)
   w.cylinder(Vector3(x,.08,z),.06,.16,"273b46",p)
   var rotor=Node3D.new();rotor.position=Vector3(x,.17,z);rotor.set_meta("rotor",true);p.add_child(rotor)
   for angle in [0,PI/2]:w.box(Vector3.ZERO,Vector3(.43,.018,.055),"c1cbd0",rotor).rotation.y=angle
 for side in [-1,1]:rod(w,Vector3(side*.23,-.13,-.16),Vector3(side*.23,-.38,.15),.022,"344650",p)
 batch_static(p,[])

static func batch_static(parent: Node3D,exclude: Array) -> void:
 var groups={}
 var sources=[]
 for node in parent.get_children():
  if not node is MeshInstance3D or exclude.has(node) or node.mesh==null or node.has_meta("dynamic_snow"):continue
  if node.mesh.get_surface_count()!=1:continue
  var mat=node.material_override if node.material_override!=null else node.mesh.surface_get_material(0)
  if mat==null:continue
  # Vertex-colored tree/terrain meshes are already efficient and need their own data.
  var arrays=node.mesh.surface_get_arrays(0)
  if arrays[Mesh.ARRAY_COLOR]!=null:continue
  var key=mat.get_instance_id()
  if not groups.has(key):groups[key]={"v":PackedVector3Array(),"n":PackedVector3Array(),"mat":mat}
  var batch=groups[key]
  var order=arrays[Mesh.ARRAY_INDEX]
  var verts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var norms: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
  var length=verts.size() if order==null or order.is_empty() else order.size()
  var normal_basis=node.basis.inverse().transposed()
  for i in range(length):
   var index=i if order==null or order.is_empty() else order[i]
   batch.v.append(node.transform*verts[index]);batch.n.append((normal_basis*norms[index]).normalized())
  sources.append(node)
 for key in groups:
  var batch=groups[key]
  var mesh=mesh_node(parent,batch.v,batch.n,batch.mat)
  mesh.name="StaticFinish_"+str(key)
 for node in sources:
  parent.remove_child(node);node.queue_free()
 if parent.get_script()!=null and parent.get("static_batch_count")!=null:parent.static_batch_count=groups.size()
