extends Node3D

const Scenery = preload("res://scripts/scenery.gd")
const Balance = preload("res://scripts/balance.gd")

var font = preload("res://assets/Pretendard-SemiBold.otf")
var detail_textures = {}
var rounded_meshes = {}
var helpers = []
var materials = {}
var snow = []
var snow_mesh: MeshInstance3D
var snow_grid = {}
const SNOW_GRID_MIN=Vector2i(-22,-15)
const SNOW_GRID_MAX=Vector2i(64,43)
const SNOW_CHUNK_MIN=Vector2i(-3,-2)
const SNOW_CHUNK_MAX=Vector2i(8,5)
const LEGACY_SNOW_COUNT=1082
var legacy_total_mass=0.0
const SNOW_STEP=0.2
const SNOW_SUBDIVISIONS=6
const SNOW_GROUND=0.18
const SNOW_CONTOUR=0.12
var snow_chunks={}
var snow_last_rebuild_ms=0.0
var snow_last_rebuilt_chunks=0
var dirty_chunks={}
var snow_dirty = false
var snow_rebuild_time = 0.0
var npc: Node3D
var train: Node3D
var lamps = []
var station_glass = []
var markers = []
var sun: DirectionalLight3D
var ring: MeshInstance3D
var steam: CPUParticles3D
var rng = RandomNumberGenerator.new()
var total_mass = 0.0
var environment: Environment
var static_batch_count=0
var footprint_marks=[]
var footprint_material: ShaderMaterial
var last_step=Vector3.ZERO
var left_step=false

func material(hex: String, emission = false) -> StandardMaterial3D:
	var key=hex+str(emission)
	if materials.has(key):return materials[key]
	var m=StandardMaterial3D.new()
	# Quiet surface variation; finish and lighting carry the material, not blotches.
	var palette={"50787a":"65a9a0","b35e45":"a54b3a","b95242":"cc5d49","bf6750":"cf7459","91b5bd":"426b7a","adc6c8":"547f8e","d78045":"e8a94a","e4af70":"edb45c","eac995":"d7aa68"}
	m.albedo_color=Color(palette.get(hex,hex))
	m.roughness=0.62
	m.metallic=0.08
	var kind="paint"
	if hex in ["b7a082","ac8a6d","b59374","846f5f","bca481","d3c6a6","d4c0a0"]:
		kind="wood";m.roughness=0.77;m.metallic=0.0
	elif hex in ["3c5059","3b505a","344650","687781","c1cbd0","3e5960","4a6974","3b535d","364f58","3c5660","273b46","2f4b56","5a727b","738a92","3b5663"]:
		kind="steel";m.metallic=0.78;m.roughness=0.32
	elif hex in ["c49b6a","c19b55","d5ad6c","d4ac50","e3b462"]:
		kind="steel";m.metallic=0.76;m.roughness=0.28
	elif hex in ["324651","354f59","c79a53","be8c46","4c6874","405f6c","d9794b"]:
		kind="cloth";m.metallic=0;m.roughness=0.93
	elif hex in ["eff5f3","f3f7f2","eef4f2","e5eef0","f1f6f3","bccbd4","c7dbe5","edf5f7"]:
		kind="snow";m.metallic=0;m.roughness=0.79;m.albedo_color=Color("edf6ef")
	elif hex=="e4ba98":
		kind="skin";m.metallic=0;m.roughness=0.72
	elif hex in ["91b5bd","adc6c8","50777c"]:
		kind="glass";m.metallic=0.35;m.roughness=0.16
	if kind=="paint":
		m.clearcoat_enabled=true;m.clearcoat=0.28;m.clearcoat_roughness=0.34
	if kind=="glass":
		m.clearcoat_enabled=true;m.clearcoat=0.85;m.clearcoat_roughness=0.1
	if kind!="skin":
		m.albedo_texture=detail_texture(kind)
		m.uv1_triplanar=true;m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*(0.7 if kind=="wood" else 1.1)
	if emission:
		m.emission_enabled=true;m.emission=Color(hex);m.emission_energy_multiplier=0.75
	materials[key]=m
	return m

func detail_texture(kind: String) -> Texture2D:
	if detail_textures.has(kind):return detail_textures[kind]
	var image=Image.create(128,128,false,Image.FORMAT_RGB8)
	var noise=FastNoiseLite.new()
	noise.seed=107;noise.frequency=0.04;noise.fractal_octaves=3
	for y in range(128):
		for x in range(128):
			var value=0.975+noise.get_noise_2d(x,y)*0.018
			if kind=="wood":value=0.93+sin(x*0.8+noise.get_noise_2d(x*0.5,y*0.1)*9)*0.025+noise.get_noise_2d(x,y)*0.025
			elif kind=="steel":value=0.975+sin(y*2.5)*0.009+noise.get_noise_2d(x,y)*0.01
			elif kind=="cloth":value=0.95+sin(x*PI)*sin(y*PI)*0.025
			image.set_pixel(x,y,Color(value,value,value))
	image.generate_mipmaps()
	var texture=ImageTexture.create_from_image(image)
	detail_textures[kind]=texture
	return texture

func box(at: Vector3, size: Vector3, color: String, parent: Node3D = null, emission = false) -> MeshInstance3D:
	if parent == null:parent = self
	var n = MeshInstance3D.new()
	n.mesh = rounded_box(size)
	n.material_override = material(color, emission)
	n.position = at
	parent.add_child(n)
	return n

func rounded_box(size: Vector3) -> ArrayMesh:
	var key = str(size)
	if rounded_meshes.has(key):return rounded_meshes[key]
	var half = size*0.5
	var radius = clampf(minf(size.x,minf(size.y,size.z))*0.18,0.008,0.17)
	var inside = half-Vector3.ONE*radius
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	for normal in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
		var u: Vector3 = normal.cross(Vector3.UP if abs(normal.y)<0.9 else Vector3.RIGHT).normalized()
		var v: Vector3 = u.cross(normal)
		var extent_u = absf(u.dot(half))
		var extent_v = absf(v.dot(half))
		var extent_n = absf(normal.dot(half))
		var coords_u = [-extent_u,-extent_u+radius*0.15,-extent_u+radius*0.5,-extent_u+radius,extent_u-radius,extent_u-radius*0.5,extent_u-radius*0.15,extent_u]
		var coords_v = [-extent_v,-extent_v+radius*0.15,-extent_v+radius*0.5,-extent_v+radius,extent_v-radius,extent_v-radius*0.5,extent_v-radius*0.15,extent_v]
		for x in range(coords_u.size()-1):
			for y in range(coords_v.size()-1):
				var quad = []
				for corner in [Vector2i(x,y),Vector2i(x+1,y),Vector2i(x+1,y+1),Vector2i(x,y+1)]:
					var p = normal*extent_n+u*coords_u[corner.x]+v*coords_v[corner.y]
					var nearest = p.clamp(-inside,inside)
					var n = (p-nearest).normalized()
					quad.append([nearest+n*radius,n])
				for index in [0,1,2,0,2,3]:
					vertices.append(quad[index][0])
					normals.append(quad[index][1])
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	rounded_meshes[key] = mesh
	return mesh

func cylinder(at: Vector3, radius: float, height: float, color: String, parent: Node3D = null, top = -1.0) -> MeshInstance3D:
	if parent == null:parent = self
	var n = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0 else top
	mesh.height = height
	mesh.radial_segments = 32
	n.mesh = mesh
	n.material_override = material(color)
	n.position = at
	parent.add_child(n)
	return n

func capsule(at: Vector3, radius: float, height: float, color: String, parent: Node3D) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	var mesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	mesh.rings = 10
	n.mesh = mesh
	n.material_override = material(color)
	n.position = at
	parent.add_child(n)
	return n

func sign_text(text: String, at: Vector3, size = 50, color = Color("fff5cf"), parent: Node3D = null) -> Label3D:
	if parent == null:parent = self
	var l = Label3D.new()
	l.text = text
	l.font = font
	l.font_size = size
	l.pixel_size = 0.01
	l.position = at
	l.modulate = color
	l.outline_size = 0
	l.no_depth_test = false
	parent.add_child(l)
	return l

func build() -> void:
	rng.seed = 293817
	Scenery.lighting(self)
	box(Vector3(0,-0.7,0), Vector3(360,1.4,360), "a0b7c2")
	box(Vector3(0,-0.12,0), Vector3(360,0.3,360), "c7dbe5")
	# Expanded forecourt and approaches retain the same human-scale station.
	# Slate platform beneath the snow, with warm wood along its edge.
	var yard=MeshInstance3D.new();yard.name="ExpandedYardGround"
	var yard_plane=PlaneMesh.new();yard_plane.size=Vector2(200,160);yard.mesh=yard_plane;yard.position.y=.145
	var yard_material=ShaderMaterial.new();yard_material.shader=preload("res://assets/yard_ground.gdshader");yard.material_override=yard_material
	yard.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(yard)
	box(Vector3(-4,0.1,4.65), Vector3(44,0.22,0.34), "bca481")
	for x in range(-25,19,3):
		box(Vector3(x,0.155,-0.5),Vector3(0.035,0.02,10),"a8bac0")
	box(Vector3(0,0.02,8), Vector3(116,0.22,4.3), "74838a")
	for x in range(-58,59,2):
		box(Vector3(x,0.2,8),Vector3(0.3,0.24,3.7),"726c65")
	for z in [6.85,9.15]:
		box(Vector3(0,0.38,z),Vector3(118,0.17,0.17),"687781")
		box(Vector3(0,0.48,z),Vector3(118,0.035,0.1),"c1cbd0")
	_build_station()
	_build_train()
	_build_heater()
	_build_props()
	_build_npc()
	_build_yard_details()
	_build_landscape()
	Scenery.station_details(self)
	Scenery.train_details(self)
	Scenery.workshop_details(self)
	_build_snow()
	_build_weather()
	var torus = TorusMesh.new()
	torus.inner_radius = 1.1
	torus.outer_radius = 1.112
	torus.rings = 32
	torus.ring_segments = 6
	ring = MeshInstance3D.new()
	ring.mesh = torus
	var outline = StandardMaterial3D.new()
	outline.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	outline.albedo_color=Color(.87,.93,.94,.30)
	ring.material_override = outline
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	add_child(ring)
	Scenery.batch_static(self,[snow_mesh,ring]+station_glass)
	Scenery.batch_static(train,[])

func _build_station() -> void:
	box(Vector3(-8,0.3,-11),Vector3(20,0.6,9),"8c9fa5")
	box(Vector3(-8,2.7,-11),Vector3(18,5.2,8),"50787a")
	for y in range(1,12):
		box(Vector3(-8,y*0.43,-6.98),Vector3(18.05,0.055,0.07),"436a6d")
	for x in [-16.7,0.7]:
		box(Vector3(x,2.7,-6.87),Vector3(0.23,5.1,0.25),"d4d4bc")
	for x in [-14.3,-10.9,-3.5]:
		box(Vector3(x,2.65,-6.84),Vector3(2.05,2.25,0.18),"d5d3b9")
		var glass = box(Vector3(x,2.65,-6.72),Vector3(1.76,1.93,0.09),"91b5bd")
		station_glass.append(glass)
		box(Vector3(x,2.65,-6.64),Vector3(0.09,1.97,0.08),"e0d9bd")
		box(Vector3(x,2.65,-6.64),Vector3(1.8,0.08,0.08),"e0d9bd")
		box(Vector3(x,1.42,-6.64),Vector3(2.25,0.16,0.45),"e7e9dd")
	box(Vector3(-7.15,1.65,-6.75),Vector3(1.75,3.05,0.3),"d3c6a6")
	box(Vector3(-7.15,2.12,-6.55),Vector3(1.29,1.6,0.09),"50777c")
	box(Vector3(-6.6,1.2,-6.46),Vector3(0.12,0.13,0.13),"c19b55")
	box(Vector3(-8,4.65,-6.57),Vector3(8.4,0.95,0.26),"244e59")
	sign_text("설  원  역",Vector3(-8,4.66,-6.4),70)
	sign_text("SNOWBOUND",Vector3(-8,4.15,-6.37),17,Color("e0d6b7"))
	for side in [-1,1]:
		var roof = box(Vector3(-8,6.0,-11+side*2.38),Vector3(20.2,0.35,5.4),"b35e45")
		roof.rotation.x = side*0.48
		var cap = box(Vector3(-8,6.25,-11+side*2.38),Vector3(19.9,0.3,5.15),"eff5f3")
		cap.rotation.x = side*0.48
	box(Vector3(-8,7.37,-11),Vector3(20.3,0.25,0.36),"f3f7f2")
	box(Vector3(-14,7.15,-12),Vector3(0.9,2.2,1.1),"9c7463")
	box(Vector3(-14,8.33,-12),Vector3(1.22,0.2,1.4),"eff5f3")
	# A little clock above the platform.
	var clock_face = cylinder(Vector3(-1,3.8,-6.5),0.46,0.13,"e5dfc4")
	clock_face.rotation.x = PI/2
	box(Vector3(-1,3.91,-6.39),Vector3(0.05,0.28,0.05),"3e5f68")
	box(Vector3(-0.85,3.8,-6.39),Vector3(0.3,0.05,0.05),"3e5f68")

func _build_train() -> void:
	train = Node3D.new()
	train.position = Vector3(-3,0,8)
	add_child(train)
	box(Vector3(0,1.05,0),Vector3(7.5,0.55,3.15),"3c5059",train)
	box(Vector3(-0.7,2.55,0),Vector3(4.8,2.6,2.85),"b95242",train)
	box(Vector3(-0.7,3.1,0),Vector3(4.86,0.22,2.9),"dfcaa3",train)
	box(Vector3(-0.7,4.02,0),Vector3(5.3,0.35,3.3),"364f58",train)
	box(Vector3(-0.7,4.23,0),Vector3(5.15,0.18,3.18),"eef4f2",train)
	for x in [-2.2,-0.5,1.1]:
		for z in [-1.46,1.46]:
			box(Vector3(x,3.15,z),Vector3(1.13,1.0,0.06),"adc6c8",train)
			box(Vector3(x,2.1,z),Vector3(1.2,0.06,0.06),"e0b591",train)
	var boiler = cylinder(Vector3(2.5,2.2,0),1.03,2.5,"ae5042",train)
	boiler.rotation.z = PI/2
	cylinder(Vector3(2.8,3.4,0),0.35,1.2,"3b535d",train,0.48)
	box(Vector3(4.0,1.1,0),Vector3(0.45,0.55,3.4),"2f4b56",train)
	for x in [-2.3,0.6,2.8]:
		for z in [-1.5,1.5]:
			var wheel = cylinder(Vector3(x,0.8,z),0.68,0.23,"344650",train)
			wheel.rotation.x = PI/2
			var hub = cylinder(Vector3(x,0.8,z*1.1),0.3,0.09,"c49b6a",train)
			hub.rotation.x = PI/2
	# Passenger carriage.
	box(Vector3(-9.1,1.1,0),Vector3(8.5,0.45,3.05),"3b505a",train)
	box(Vector3(-9.1,2.6,0),Vector3(8.3,2.7,3.0),"bf6750",train)
	box(Vector3(-9.1,2.6,0),Vector3(8.35,0.3,3.05),"e4d4b0",train)
	box(Vector3(-9.1,4.1,0),Vector3(8.8,0.3,3.4),"3c5660",train)
	box(Vector3(-9.1,4.3,0),Vector3(8.65,0.2,3.25),"f1f6f3",train)
	for x in [-12,-10,-8,-6]:
		for z in [-1.53,1.53]:
			box(Vector3(x,3.12,z),Vector3(1.3,1.25,0.06),"eac995",train,true)
	for x in [-11.8,-6.5]:
		for z in [-1.57,1.57]:
			var wheel = cylinder(Vector3(x,0.75,z),0.61,0.2,"344650",train)
			wheel.rotation.x = PI/2
	steam = CPUParticles3D.new()
	steam.position = Vector3(2.8,4.1,0)
	steam.amount = 28
	steam.lifetime = 3.5
	steam.direction = Vector3.UP
	steam.spread = 15
	steam.gravity = Vector3(-0.15,0.22,0)
	steam.initial_velocity_min = 0.4
	steam.initial_velocity_max = 0.8
	steam.scale_amount_min = 0.35
	steam.scale_amount_max = 0.75
	var puff = SphereMesh.new()
	puff.radial_segments = 24
	puff.rings = 12
	steam.mesh = puff
	var sm = material("e2e8eb").duplicate()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color.a = 0.35
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam.material_override = sm
	var fade=Gradient.new()
	fade.colors=PackedColorArray([Color(1,1,1,0.45),Color(1,1,1,0)])
	steam.color_ramp=fade
	var growth=Curve.new()
	growth.add_point(Vector2(0,0.35))
	growth.add_point(Vector2(1,1.6))
	steam.scale_amount_curve=growth
	train.add_child(steam)

func _build_heater() -> void:
	box(Vector3(9,0.2,-3),Vector3(4.5,0.4,3.8),"b7bdaf")
	box(Vector3(9,1.0,-3),Vector3(2.5,1.7,2.25),"d78045")
	box(Vector3(9,1.94,-3),Vector3(2.8,0.25,2.5),"e4af70")
	box(Vector3(9,2.1,-3),Vector3(1.7,0.15,1.35),"3e5960")
	box(Vector3(9,1.0,-1.83),Vector3(1.7,0.9,0.08),"ffd08a",self,true)
	for x in [8.5,9.0,9.5]: box(Vector3(x,1,-1.75),Vector3(0.055,0.85,0.08),"926348")
	cylinder(Vector3(10,2.8,-3.5),0.18,2.3,"5a727b")
	sign_text("융 설 기",Vector3(9,1.58,-1.69),23)
	var light = OmniLight3D.new()
	light.position = Vector3(9,1.6,-1)
	light.light_color = Color("ffb65c")
	light.light_energy = 2
	light.omni_range = 5
	add_child(light)
	box(Vector3(14,0.65,-4),Vector3(2.6,1.3,1.2),"607f80")
	box(Vector3(14,1.4,-4),Vector3(2.9,0.25,1.55),"d4c0a0")
	box(Vector3(14,2.2,-4.4),Vector3(2.6,1.2,0.18),"2a535d")
	sign_text("하 늘 의 작 업 실",Vector3(14,2.22,-4.28),21)
	box(Vector3(13.5,1.65,-3.9),Vector3(0.5,0.35,0.5),"dd9e59")
	box(Vector3(14.4,1.6,-4),Vector3(0.7,0.25,0.5),"aec7cc")

func _build_props() -> void:
	for x in [-21,-4,17]:
		cylinder(Vector3(x,2.7,3.6),0.12,5.4,"4a6974")
		box(Vector3(x,5.3,3.6),Vector3(1.3,0.16,0.8),"e4edea")
		box(Vector3(x,5.03,3.6),Vector3(0.9,0.4,0.56),"d3c19a")
		var light = OmniLight3D.new()
		light.position = Vector3(x,4.7,3.6)
		light.light_color = Color("ffc779")
		light.light_energy = 0.0
		light.omni_range = 8
		add_child(light)
		lamps.append(light)
	for x in [-19,2]:
		box(Vector3(x,0.8,-3.8),Vector3(3.8,0.2,1.1),"ac8a6d")
		box(Vector3(x,1.5,-4.25),Vector3(3.8,0.9,0.17),"b59374")
		for dx in [-1.3,1.3]:box(Vector3(x+dx,0.45,-3.8),Vector3(0.15,0.8,0.8),"52707a")
	box(Vector3(18,0.8,12),Vector3(1.3,1.5,1.1),"b47852")
	box(Vector3(18,1.1,12),Vector3(0.4,1.8,0.3),"48626d").rotation.z = -0.4
	cylinder(Vector3(20,2.8,11.5),0.09,5.5,"738a92")
	box(Vector3(20,4.9,11.5),Vector3(0.7,1.6,0.4),"3b5663")
	box(Vector3(20,5.25,11.72),Vector3(0.36,0.36,0.04),"ba6b57",self,true)
	for x in range(-55,56,3):
		box(Vector3(x,0.8,-39),Vector3(0.16,1.8,0.16),"a8a28f")
	box(Vector3(0,1.0,-39),Vector3(112,0.12,0.13),"c5bdab")
	box(Vector3(0,0.55,-39),Vector3(112,0.12,0.13),"c5bdab")
	markers.append(_marker("융설기 · 눈을 코인으로",Vector3(9,3.2,-3),Color("ffe2b0")))
	markers.append(_marker("정비사 하늘 · E 대화",Vector3(14,3.2,-1.8),Color("ffe2ad")))
	markers.append(_marker("전력 배전반",Vector3(-4,2,1.7),Color("fff1c9")))
	box(Vector3(-4,0.75,1.7),Vector3(0.85,1.5,0.6),"4c737c")
	box(Vector3(-4,1.0,2.04),Vector3(0.22,0.35,0.06),"e3b462")
	markers.append(_marker("선로 전환기",Vector3(18,2.8,12),Color("fff1c9")))
	markers.append(_marker("역사 입구",Vector3(-7,3.7,-5.8),Color("fff1c9")))
	markers.append(_marker("눈 속에 묻힌 마지막 열차",Vector3(-7,7.5,8),Color("fff1c9")))
	for point in [[Vector3(-27,0,-7),"서쪽 수탑 작업장"],[Vector3(27,0,-17),"동쪽 적설 구역"],[Vector3(8,0,-20),"남쪽 제설 마당"]]:
		var at: Vector3=point[0]
		cylinder(at+Vector3(0,1.05,0),.055,2.1,"846f5f")
		box(at+Vector3(0,2.14,0),Vector3(3.2,.76,.14),"315766")
		sign_text(point[1],at+Vector3(0,2.14,.08),19,Color("fff4d9"))

func _build_npc() -> void:
	Scenery.mechanic(self)

func _marker(text: String, at: Vector3, color: Color) -> Label3D:
	var l = sign_text(text,at,25,color)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 2
	l.outline_modulate = Color("fff8e5")
	l.modulate = Color("62492f")
	l.no_depth_test = false
	l.visibility_range_begin = 3.2
	l.visibility_range_end = 28
	l.visibility_range_end_margin = 8
	return l

func _build_landscape() -> void:
	Scenery.landscape(self)

func _build_yard_details() -> void:
	# Platform canopy and steelwork. The warning paint is revealed by clearing snow.
	for x in [-16,-7,1]:
		cylinder(Vector3(x,2.35,-3.6),0.115,4.7,"3c5059")
		box(Vector3(x,0.14,-3.6),Vector3(0.55,0.24,0.55),"687781")
		box(Vector3(x,3.98,-3.6),Vector3(1.2,0.1,0.12),"3c5059").rotation.z=0.6
	box(Vector3(-7.5,4.65,-4.6),Vector3(20,0.22,3.4),"364f58")
	box(Vector3(-7.5,4.85,-4.6),Vector3(20.1,0.18,3.5),"bccbd4")
	for x in range(-17,3):
		box(Vector3(x,4.73,-4.6),Vector3(0.065,0.17,3.42),"687781")
	for x in range(-24,20):
		box(Vector3(x,0.177,4.15),Vector3(0.6,0.03,0.24),"d4ac50")
	# A physical departures board, storage crates and a wall-mounted tool rack.
	box(Vector3(-19.4,1.55,-5),Vector3(2.5,2.9,0.26),"3c5059")
	box(Vector3(-19.4,1.6,-4.83),Vector3(2.25,2.5,0.06),"22353e")
	sign_text("설원역 운행 안내",Vector3(-19.4,2.45,-4.76),21,Color("e0cc8c"))
	sign_text("07:30  마지막 열차\n\n폭설로 운행 중지\n제설 작업 중",Vector3(-19.4,1.5,-4.75),15,Color("d5d8cd"))
	for p in [Vector3(18,0.55,-5.4),Vector3(20,0.55,-5.3),Vector3(19.1,1.55,-5.4)]:
		box(p,Vector3(1.6,1.0,1.25),"ac8a6d")
		for dx in [-0.6,0.6]:box(p+Vector3(dx,0,0.64),Vector3(0.08,0.94,0.035),"3c5059")
	for x in [13.2,14,14.8]:
		cylinder(Vector3(x,2.3,-4.22),0.025,1.05,"b7a082")
		box(Vector3(x,1.85,-4.17),Vector3(0.27,0.28,0.07),"687781")
	# Industrial melt station: grille, gauges, hazard paint and a visible intake.
	for x in range(7,12):
		box(Vector3(x,0.435,-1.45),Vector3(0.54,0.035,0.28),"ddae43").rotation.y=0.35
	for x in [8.3,8.65,9,9.35,9.7]:
		box(Vector3(x,1.02,-1.68),Vector3(0.075,0.92,0.07),"3c5059")
	var gauge = cylinder(Vector3(10.31,1.35,-2.2),0.24,0.08,"d6c6a0")
	gauge.rotation.z = PI/2
	for z in [-3.6,-3.25,-2.9]:box(Vector3(10.28,0.6,z),Vector3(0.06,0.12,0.21),"3c5059")
	# Locomotive fittings: steel boiler bands, pipes, vent slats and buffers.
	for x in [1.5,2.25,3.1]:
		var band = cylinder(Vector3(x,2.2,0),1.07,0.08,"687781",train)
		band.rotation.z = PI/2
	for z in [-1.48,1.48]:
		box(Vector3(0.1,1.45,z),Vector3(6.5,0.1,0.1),"c49b6a",train)
		for x in [-2.6,-2.3,-2.0,-1.7]:box(Vector3(x,2.0,z),Vector3(0.08,0.42,0.06),"3c5059",train)
	for z in [-1.1,1.1]:
		var buffer = cylinder(Vector3(4.28,1.12,z),0.25,0.38,"344650",train)
		buffer.rotation.z=PI/2
	var front = cylinder(Vector3(3.8,2.2,0),0.9,0.08,"364f58",train)
	front.rotation.z=PI/2
	sign_text("SN 07",Vector3(0.1,1.8,1.52),22,Color("d5c09a"),train)

func _build_snow() -> void:
	# Isolate gameplay randomness from art generation; retain the v0.5 snow layout.
	var snow_random=RandomNumberGenerator.new()
	snow_random.seed=293817
	for _i in range(90):snow_random.randf()
	var index = 0
	for ix in range(43):
		for iz in range(29):
			var x = -25.2 + ix*1.2
			var z = -17.4 + iz*1.2
			if x > -18 and x < 2 and z > -15.6 and z < -6.65: continue
			if Vector2(x-9,z+3).length() < 3.5: continue
			if Vector2(x-14,z+4).length() < 2.4: continue
			if Vector2(x-14,z+1.8).length() < 2.4: continue
			if Vector2(x-6,z-0.0).length() < 2.0: continue
			if Vector2(x-16,z-2.0).length() < 1.6: continue
			# One continuous snowpack: a deep avalanche buries the train, with shallower drifts across the yard.
			var train_drift = exp(-pow((x+6.0)/17.0,4)-pow((z-8.0)/5.8,4))
			var entrance_drift = exp(-pow((x+8.0)/10.0,2)-pow((z+3.2)/3.6,2))
			var h = 0.48+0.10*sin(x*0.35)*cos(z*0.32)+snow_random.randf_range(0.0,0.06)+5.6*train_drift+1.4*entrance_drift
			var zone = -1
			if z > 5.3 and z < 10.7: zone = 1
			elif z >= -4 and z < 4.8 and x > -22 and x < 18: zone = 0
			elif z >= -6.65 and z < -4 and x > -17 and x < 2: zone = 2
			var tile = {"x":x,"z":z,"h":h,"max":h,"density":Balance.density(x,z),"zone":zone,"i":index,"gx":ix,"gz":iz}
			snow.append(tile)
			snow_grid[Vector2i(ix,iz)] = tile
			total_mass += h*tile.density*8.0
			index += 1
	# Append the larger snow field after the legacy cells, preserving their IDs.
	legacy_total_mass=total_mass
	for ix in range(SNOW_GRID_MIN.x,SNOW_GRID_MAX.x+1):
		for iz in range(SNOW_GRID_MIN.y,SNOW_GRID_MAX.y+1):
			if ix>=0 and ix<43 and iz>=0 and iz<29:continue
			var x=-25.2+ix*1.2;var z=-17.4+iz*1.2
			var edge_x=51.6-maxf(.35,1+.8*sin(z*.17)+.4*cos(z*.37))
			var edge_z_low=-35.4+maxf(.35,1+.8*sin(x*.15+.7))
			var edge_z_high=34.2-maxf(.35,1+.8*cos(x*.18-.4))
			if absf(x)>edge_x or z<edge_z_low or z>edge_z_high:continue
			if Vector2(x+30,z+5).length()<2.5:continue
			var west=4.6*exp(-pow((x+36)/13,2)-pow((z-16)/11,2))
			var east=4.2*exp(-pow((x-36)/12,2)-pow((z+2)/17,2))
			var south=3.2*exp(-pow((x-2)/24,2)-pow((z+28)/8.5,2))
			var outside=maxf(maxf(-25.2-x,x-25.2),maxf(-17.4-z,z-16.2))
			var h=.68+.15*sin(x*.17+z*.08)*cos(z*.23)+(west+east+south)*smoothstep(0,6,outside)
			var tile={"x":x,"z":z,"h":h,"max":h,"density":Balance.density(x,z),"zone":-1,"i":index,"gx":ix,"gz":iz}
			snow.append(tile);snow_grid[Vector2i(ix,iz)]=tile
			total_mass+=h*tile.density*8;index+=1
	var snow_material=ShaderMaterial.new()
	snow_material.shader=preload("res://assets/snow.gdshader")
	# Include empty chunks: a curved bank may extend across a logical cell boundary.
	for cx in range(SNOW_CHUNK_MIN.x,SNOW_CHUNK_MAX.x+1):
		for cz in range(SNOW_CHUNK_MIN.y,SNOW_CHUNK_MAX.y+1):
			var key=Vector2i(cx,cz)
			var node=MeshInstance3D.new();node.name="SnowChunk_%d_%d" % [cx,cz]
			node.set_meta("dynamic_snow",true);node.material_override=snow_material
			add_child(node)
			if snow_mesh==null:snow_mesh=node
			snow_chunks[key]={"node":node}
	_rebuild_snow_surface()

func update_tile(tile: Dictionary) -> void:
	snow_dirty=true
	# Cubic support plus a normal-sampling halo, including both sides of a seam.
	for dx in [-3,0,3]:
		for dz in [-3,0,3]:
			var key=Vector2i(floori((tile.gx+dx)/8.0),floori((tile.gz+dz)/8.0))
			if snow_chunks.has(key):dirty_chunks[key]=true

func snow_weights(t: float) -> Vector4:
	var inv=1.0-t
	return Vector4(inv*inv*inv,3*t*t*t-6*t*t+4,-3*t*t*t+3*t*t+3*t+1,t*t*t)/6.0

func sample_snow(at: Vector2) -> Vector2:
	# A non-negative cubic B-spline is C2 continuous and cannot overshoot its
	# control heights. Missing and fully cleared cells have zero occupancy.
	var grid=(at-Vector2(-25.2,-17.4))/1.2
	var gx=floori(grid.x);var gz=floori(grid.y)
	var wx=snow_weights(grid.x-gx);var wz=snow_weights(grid.y-gz)
	var height=0.0;var coverage=0.0
	for ix in range(4):
		for iz in range(4):
			var tile=snow_grid.get(Vector2i(gx+ix-1,gz+iz-1),{})
			if tile.is_empty() or tile.h<=.000001:continue
			var weight=wx[ix]*wz[iz]
			coverage+=weight
			# Keep the final tiny, collectible remnants visible.
			height+=maxf(.08,tile.h)*weight
	return Vector2(SNOW_GROUND+height*smoothstep(SNOW_CONTOUR,.58,coverage),coverage)

func snow_chunk_bounds(key: Vector2i) -> Rect2i:
	var first=key*8*SNOW_SUBDIVISIONS
	var last=(key+Vector2i.ONE)*8*SNOW_SUBDIVISIONS
	if key.x==SNOW_CHUNK_MIN.x:first.x=(SNOW_GRID_MIN.x-2)*SNOW_SUBDIVISIONS
	if key.y==SNOW_CHUNK_MIN.y:first.y=(SNOW_GRID_MIN.y-2)*SNOW_SUBDIVISIONS
	if key.x==SNOW_CHUNK_MAX.x:last.x=(SNOW_GRID_MAX.x+3)*SNOW_SUBDIVISIONS
	if key.y==SNOW_CHUNK_MAX.y:last.y=(SNOW_GRID_MAX.y+3)*SNOW_SUBDIVISIONS
	return Rect2i(first,last-first)

func snow_sample_position(key: Vector2i) -> Vector2:
	return Vector2(-25.8,-18.0)+Vector2(key)*SNOW_STEP

func snow_raster_samples(bounds: Rect2i) -> Dictionary:
	# Separable spline evaluation reuses each horizontal row instead of looking
	# up sixteen gameplay cells for every fine mesh vertex.
	var columns=bounds.size.x+1
	var x_cells=PackedInt32Array();var x_weights=[]
	for gx in range(bounds.position.x,bounds.end.x+1):
		var coordinate=float(gx)/SNOW_SUBDIVISIONS-.5
		var cell=floori(coordinate)
		x_cells.append(cell);x_weights.append(snow_weights(coordinate-cell))
	var row_min=floori(float(bounds.position.y)/SNOW_SUBDIVISIONS-.5)-1
	var row_max=floori(float(bounds.end.y)/SNOW_SUBDIVISIONS-.5)+2
	var rows={}
	for gz in range(row_min,row_max+1):
		var row=PackedVector2Array();row.resize(columns)
		for column in range(columns):
			var values=Vector2.ZERO;var weights: Vector4=x_weights[column]
			for i in range(4):
				var tile=snow_grid.get(Vector2i(x_cells[column]+i-1,gz),{})
				if tile.is_empty() or tile.h<=.000001:continue
				values+=Vector2(maxf(.08,tile.h),1)*weights[i]
			row[column]=values
		rows[gz]=row
	var samples={}
	for gz in range(bounds.position.y,bounds.end.y+1):
		var coordinate=float(gz)/SNOW_SUBDIVISIONS-.5;var cell=floori(coordinate)
		var weights=snow_weights(coordinate-cell)
		var row_a: PackedVector2Array=rows[cell-1];var row_b: PackedVector2Array=rows[cell]
		var row_c: PackedVector2Array=rows[cell+1];var row_d: PackedVector2Array=rows[cell+2]
		for column in range(columns):
			var value=row_a[column]*weights.x+row_b[column]*weights.y+row_c[column]*weights.z+row_d[column]*weights.w
			samples[Vector2i(bounds.position.x+column,gz)]=Vector2(SNOW_GROUND+value.x*smoothstep(SNOW_CONTOUR,.58,value.y),value.y)
	return samples

func _rebuild_snow_surface(max_chunks=0) -> void:
	var start=Time.get_ticks_usec()
	var targets=snow_chunks.keys() if dirty_chunks.is_empty() else dirty_chunks.keys()
	if max_chunks>0 and targets.size()>max_chunks:
		var oldest=targets[0];var nearest_key=oldest;var nearest_distance=INF
		var actor=get_parent().get("player")
		if is_instance_valid(actor):
			for key in targets:
				var center=snow_sample_position(key*8*SNOW_SUBDIVISIONS+Vector2i.ONE*4*SNOW_SUBDIVISIONS)
				var distance=center.distance_squared_to(Vector2(actor.position.x,actor.position.z))
				if distance<nearest_distance:nearest_distance=distance;nearest_key=key
		var batch=[nearest_key]
		for key in targets:
			if batch.size()>=max_chunks:break
			if key!=nearest_key:batch.append(key)
		targets=batch
	if max_chunks>0:
		# Per-chunk samples avoid rasterizing the empty rectangle between distant
		# drone edits. One nearby chunk plus oldest queued edits prevents starvation.
		for key in targets:
			var bounds=snow_chunk_bounds(key).grow(1)
			var samples=snow_raster_samples(bounds)
			_rebuild_snow_chunk(key,samples)
			_stitch_snow_edges(key,samples)
	else:
		_rebuild_snow_targets(targets)
	snow_last_rebuilt_chunks=targets.size()
	snow_last_rebuild_ms=(Time.get_ticks_usec()-start)/1000.0
	for key in targets:dirty_chunks.erase(key)
	snow_dirty=not dirty_chunks.is_empty()

func _rebuild_snow_targets(targets: Array) -> void:
	var first=Vector2i(10000,10000);var last=Vector2i(-10000,-10000)
	for key in targets:
		var bounds=snow_chunk_bounds(key)
		first=first.min(bounds.position-Vector2i.ONE);last=last.max(bounds.end+Vector2i.ONE)
	var samples=snow_raster_samples(Rect2i(first,last-first))
	for key in targets:_rebuild_snow_chunk(key,samples)

func _stitch_snow_edges(key: Vector2i,samples: Dictionary) -> void:
	# Neighbor interiors may wait for their budgeted turn; shared edge vertices
	# move together immediately so the asynchronous patches never tear apart.
	var bounds=snow_chunk_bounds(key)
	for dx in [-1,0,1]:
		for dz in [-1,0,1]:
			if dx==0 and dz==0:continue
			var neighbor=key+Vector2i(dx,dz)
			if not snow_chunks.has(neighbor):continue
			var arrays=snow_chunks[neighbor].get("arrays",[])
			if arrays.is_empty():continue
			var other=snow_chunk_bounds(neighbor)
			var first=bounds.position.max(other.position);var last=bounds.end.min(other.end)
			if first.x>last.x or first.y>last.y:continue
			var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			for gx in range(first.x,last.x+1):
				for gz in range(first.y,last.y+1):
					var point=Vector2i(gx,gz);var index=(gz-other.position.y)*(other.size.x+1)+gx-other.position.x
					var position=vertices[index];position.y=samples[point].x;vertices[index]=position
					var slope_x=(samples[point+Vector2i.RIGHT].x-samples[point+Vector2i.LEFT].x)/(2*SNOW_STEP)
					var slope_z=(samples[point+Vector2i.DOWN].x-samples[point+Vector2i.UP].x)/(2*SNOW_STEP)
					normals[index]=Vector3(-slope_x,1,-slope_z).normalized()
			arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals
			var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			snow_chunks[neighbor].arrays=arrays;snow_chunks[neighbor].node.mesh=mesh

func snow_contour_vertex(a: int,b: int,vertices: PackedVector3Array,normals: PackedVector3Array,coverage: PackedFloat32Array,edges: Dictionary) -> int:
	var key=Vector2i(mini(a,b),maxi(a,b))
	if edges.has(key):return edges[key]
	var t=(SNOW_CONTOUR-coverage[a])/(coverage[b]-coverage[a])
	var point=vertices[a].lerp(vertices[b],t);point.y=SNOW_GROUND
	var index=vertices.size();vertices.append(point);normals.append(Vector3.UP)
	coverage.append(SNOW_CONTOUR);edges[key]=index
	return index

func snow_clip_triangle(a: int,b: int,c: int,vertices: PackedVector3Array,normals: PackedVector3Array,coverage: PackedFloat32Array,indices: PackedInt32Array,edges: Dictionary) -> void:
	var polygon=[];var triangle=[a,b,c]
	for i in range(3):
		var current=triangle[i];var next=triangle[(i+1)%3]
		var inside=coverage[current]>SNOW_CONTOUR
		if inside:polygon.append(current)
		if inside!=(coverage[next]>SNOW_CONTOUR):polygon.append(snow_contour_vertex(current,next,vertices,normals,coverage,edges))
	for i in range(1,polygon.size()-1):indices.append_array(PackedInt32Array([polygon[0],polygon[i],polygon[i+1]]))

func _rebuild_snow_chunk(key: Vector2i,samples: Dictionary) -> void:
	var bounds=snow_chunk_bounds(key);var columns=bounds.size.x+1
	var vertices=PackedVector3Array();var normals=PackedVector3Array()
	var coverage=PackedFloat32Array();var indices=PackedInt32Array();var edges={}
	for gz in range(bounds.position.y,bounds.end.y+1):
		for gx in range(bounds.position.x,bounds.end.x+1):
			var point=Vector2i(gx,gz);var sample: Vector2=samples[point]
			var position_xz=snow_sample_position(point)
			vertices.append(Vector3(position_xz.x,sample.x,position_xz.y));coverage.append(sample.y)
			var dx=(samples[point+Vector2i.RIGHT].x-samples[point+Vector2i.LEFT].x)/(2*SNOW_STEP)
			var dz=(samples[point+Vector2i.DOWN].x-samples[point+Vector2i.UP].x)/(2*SNOW_STEP)
			normals.append(Vector3(-dx,1,-dz).normalized())
	for row in range(bounds.size.y):
		for column in range(bounds.size.x):
			var a=row*columns+column;var b=a+1;var d=a+columns;var c=d+1
			if minf(minf(coverage[a],coverage[b]),minf(coverage[c],coverage[d]))>SNOW_CONTOUR:
				indices.append_array(PackedInt32Array([a,b,c,a,c,d]))
			elif maxf(maxf(coverage[a],coverage[b]),maxf(coverage[c],coverage[d]))>SNOW_CONTOUR:
				snow_clip_triangle(a,b,c,vertices,normals,coverage,indices,edges)
				snow_clip_triangle(a,c,d,vertices,normals,coverage,indices,edges)
	var mesh=ArrayMesh.new()
	var arrays=[]
	if not indices.is_empty():
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_INDEX]=indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	snow_chunks[key].arrays=arrays
	snow_chunks[key].node.mesh=mesh

func footstep(at: Vector3,yaw: float) -> void:
	if at.distance_to(last_step)<0.95:return
	last_step=at
	if get_snow_height(at)<0.25:return
	if footprint_material==null:
		footprint_material=ShaderMaterial.new()
		footprint_material.shader=preload("res://assets/footprint.gdshader")
	var mark=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(.23,.45)
	mark.mesh=quad;mark.material_override=footprint_material
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.rotation=Vector3(-PI/2,yaw,0)
	left_step=not left_step
	mark.position=at+Basis(Vector3.UP,yaw)*Vector3(.13 if left_step else -.13,0,0)
	mark.position.y=get_snow_height(mark.position)+.022
	add_child(mark)
	footprint_marks.append(mark)
	if footprint_marks.size()>40:footprint_marks.pop_front().queue_free()

func clear_footprints() -> void:
	for mark in footprint_marks:mark.queue_free()
	footprint_marks=[]

func _process(dt: float) -> void:
	for helper in helpers:
		if not helper.visible:continue
		for rotor in helper.get_children():
			if rotor.has_meta("rotor"):rotor.rotation.y+=dt*24
	snow_rebuild_time += dt
	if snow_dirty and snow_rebuild_time>0.02:
		_rebuild_snow_surface(2)
		snow_rebuild_time = 0.0
		for mark in footprint_marks:
			if absf(mark.position.y-get_snow_height(mark.position)-.022)>.10:mark.visible=false

func _build_weather() -> void:
	var flakes = CPUParticles3D.new()
	flakes.amount = 340
	flakes.lifetime = 12.0
	flakes.preprocess = 12.0
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(32,9,27)
	flakes.position = Vector3(0,9,0)
	flakes.direction = Vector3.DOWN
	flakes.spread = 12
	flakes.gravity = Vector3(-0.13,-0.08,0.0)
	flakes.initial_velocity_min = 0.4
	flakes.initial_velocity_max = 0.7
	flakes.scale_amount_min = 0.018
	flakes.scale_amount_max = 0.04
	var mesh=QuadMesh.new()
	mesh.size=Vector2.ONE
	flakes.mesh=mesh
	var flake_material=ShaderMaterial.new()
	flake_material.shader=preload("res://assets/snowflake.gdshader")
	flakes.material_override=flake_material
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)

func set_repaired(index: int) -> void:
	if index == 0:
		for l in lamps: l.light_energy = 2.8
		markers[2].text = "전력 복구 완료"
	if index == 1: markers[3].text = "선로 복구 완료"
	if index == 2:
		for glass in station_glass:glass.material_override = material("f1cf92",true)
		markers[4].text = "설원역 영업 준비 완료"

func is_blocked(p: Vector3) -> bool:
	if abs(p.x) > 55 or p.z < -39 or p.z > 38: return true
	if p.x > -18.4 and p.x < 1.4 and p.z > -15.6 and p.z < -6.8: return true
	if abs(p.x-9) < 1.65 and abs(p.z+3) < 1.5: return true
	if abs(p.x-14) < 1.7 and abs(p.z+4) < 0.9: return true
	if Vector2(p.x-14,p.z+1.8).length()<0.65:return true
	if train.position.x < 32 and p.x > train.position.x-13.8 and p.x < train.position.x+4.5 and abs(p.z-8)<1.85:
		if p.y<4.1 and get_snow_height(p)<4.3:return true
	return false

func get_snow_height(p: Vector3) -> float:
	return sample_snow(Vector2(p.x,p.z)).x

func get_walk_height(p: Vector3) -> float:
	var height = get_snow_height(p)
	if train.visible and train.position.x<32 and p.x>train.position.x-13.8 and p.x<train.position.x+4.5 and abs(p.z-8)<1.85:
		height = maxf(height,4.45)
	return height

func sync_helpers(count: int) -> void:
	while helpers.size()<count:
		var drone = Node3D.new()
		add_child(drone)
		Scenery.drone(self,drone)
		drone.position = Vector3(12,2+helpers.size(),0)
		helpers.append(drone)
	for i in range(helpers.size()):helpers[i].visible=i<count

func burst(at: Vector3, color = "edf5f7", amount = 12) -> void:
	var puff = CPUParticles3D.new()
	puff.position = at
	puff.amount = amount
	puff.lifetime = 0.65
	puff.one_shot = true
	puff.explosiveness = 1.0
	puff.direction = Vector3.UP
	puff.spread = 65
	puff.gravity = Vector3(0,-5,0)
	puff.initial_velocity_min = 1.5
	puff.initial_velocity_max = 3.2
	puff.scale_amount_min = 0.018
	puff.scale_amount_max = 0.065
	var mesh = SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	puff.mesh = mesh
	puff.material_override = material(color)
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff)
	puff.emitting = true
	get_tree().create_timer(1.1).timeout.connect(puff.queue_free)
	var dust=CPUParticles3D.new()
	dust.position=at;dust.amount=8;dust.lifetime=.8;dust.one_shot=true;dust.explosiveness=.8
	dust.direction=Vector3.UP;dust.spread=75;dust.gravity=Vector3(.1,.05,0)
	dust.initial_velocity_min=.3;dust.initial_velocity_max=.9
	dust.scale_amount_min=.08;dust.scale_amount_max=.22
	var quad=QuadMesh.new();quad.size=Vector2.ONE
	dust.mesh=quad
	if not detail_textures.has("dust_material"):detail_textures["dust_material"]=Scenery.soft_particle_material(Color("e3eef6"),.22)
	dust.material_override=detail_textures["dust_material"]
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	get_tree().create_timer(1.5).timeout.connect(dust.queue_free)
