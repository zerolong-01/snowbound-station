extends SubViewportContainer

# An independent 3D set: no campaign tiles, save state or gameplay lights are used.
const World=preload("res://scripts/world.gd")
const Scenery=preload("res://scripts/scenery.gd")
const Landscape=preload("res://scripts/landscape.gd")
var game
var viewport: SubViewport
var stage_world
var camera: Camera3D
var elapsed=0.0
var active=true
var base_position=Vector3(11,5.9,31)

func build(owner_game) -> void:
 game=owner_game
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 stretch=true
 viewport=SubViewport.new();viewport.name="TitleViewport"
 viewport.size=Vector2i(1920,1080);viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(viewport)
 stage_world=World.new();stage_world.name="TitleStation";viewport.add_child(stage_world)
 stage_world.set_process(false)
 Scenery.lighting(stage_world)
 # Share the bright winter daylight palette with the playable station.
 stage_world.sun.rotation_degrees=Vector3(-39,-39,0)
 stage_world.box(Vector3(0,-.55,0),Vector3(360,1,360),"c7dbe5")
 stage_world.box(Vector3(-12,.03,-1),Vector3(54,.26,11.5),"8fa5ad")
 stage_world.box(Vector3(-12,.15,4.65),Vector3(54,.18,.34),"bca481")
 stage_world.box(Vector3(0,.03,8),Vector3(120,.16,4.3),"74838a")
 for x in range(-55,56,2):stage_world.box(Vector3(x,.16,8),Vector3(.31,.21,3.7),"726c65")
 for z in [6.85,9.15]:
  stage_world.box(Vector3(0,.30,z),Vector3(118,.16,.17),"687781")
  stage_world.box(Vector3(0,.40,z),Vector3(118,.025,.1),"c1cbd0")
 # Offset the station behind the locomotive, leaving quiet foreground for the menu.
 var before=stage_world.get_children()
 stage_world._build_station();stage_world._build_yard_details();Scenery.station_details(stage_world)
 var station=Node3D.new();station.name="StationSet";stage_world.add_child(station)
 for child in stage_world.get_children():
  if not before.has(child) and child!=station:child.reparent(station,false)
 station.position.x=-9
 for glass in stage_world.station_glass:glass.material_override=stage_world.material("f1cf92",true)
 for lamp in stage_world.lamps:lamp.light_energy=1.4
 Scenery.batch_static(station,stage_world.station_glass)
 stage_world._build_train();Scenery.train_details(stage_world)
 stage_world._build_landscape();stage_world._build_weather()
 build_drifts()
 var tree=MeshInstance3D.new();tree.mesh=Landscape.tree_mesh(0)
 var needles=StandardMaterial3D.new();needles.vertex_color_use_as_albedo=true;needles.roughness=.9
 tree.material_override=needles;tree.position=Vector3(-5,0,26);tree.rotation.y=.6
 stage_world.add_child(tree)
 var lamp=SpotLight3D.new();lamp.position=Vector3(1.22,3.15,8)
 lamp.light_color=Color("ffdb9a");lamp.light_energy=4;lamp.spot_range=18;lamp.spot_angle=22
 stage_world.add_child(lamp);lamp.look_at(Vector3(18,.25,8))
 var halo=OmniLight3D.new();halo.position=Vector3(1.2,3.15,8)
 halo.light_color=Color("ffdb9a");halo.light_energy=.65;halo.omni_range=4;stage_world.add_child(halo)
 Scenery.batch_static(stage_world,[]);Scenery.batch_static(stage_world.train,[])
 camera=Camera3D.new();camera.name="TitleCamera";camera.fov=52
 camera.position=base_position;camera.far=260;camera.near=.12
 viewport.add_child(camera);camera.look_at(Vector3(-24,2.5,-2));camera.make_current()
 apply_quality(game.settings)
 game.get_viewport().disable_3d=true

func drift_height(x: float,z: float) -> float:
 var banks=[Vector4(-24,13,6,.72),Vector4(-13,14,4,.58),Vector4(-4,14,5,.55),Vector4(6,13,5,.66),Vector4(-28,1,5,.83),Vector4(4,-3,4,.73),Vector4(13,18,9,1.1),Vector4(-13,22,8,.85),Vector4(-27,18,8,1.0)]
 var h=0.0
 for bank in banks:
  var distance=pow((x-bank.x)/bank.z,2)+pow((z-bank.y)/(bank.z*.68),2)
  h+=bank.w*exp(-distance*1.5)
 var rail=exp(-pow((z-8)/2.5,4))
 var edge=1-smoothstep(55.0,70.0,maxf(absf(x),absf(z)))
 return .055+h*(1-rail)*edge

func build_drifts() -> void:
 # One smooth snow surface; banks blend into each other and leave the rails clear.
 var v=PackedVector3Array();var n=PackedVector3Array()
 var indices=PackedInt32Array()
 var columns=101;var rows=57;var step=1.4
 for row in range(rows):
  for column in range(columns):
   var x=(column-50)*step;var z=(row-20)*step
   v.append(Vector3(x,drift_height(x,z),z))
   n.append(Vector3(drift_height(x-.1,z)-drift_height(x+.1,z),.2,drift_height(x,z-.1)-drift_height(x,z+.1)).normalized())
 for row in range(rows-1):
  for column in range(columns-1):
   var i=row*columns+column
   indices.append_array(PackedInt32Array([i,i+1,i+columns+1,i,i+columns+1,i+columns]))
 var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=n;arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var snow=MeshInstance3D.new();snow.name="TitleSnowDrifts";snow.mesh=mesh
 snow.material_override=stage_world.material("eff5f3");stage_world.add_child(snow)

func apply_quality(settings: Dictionary) -> void:
 var quality=int(settings.get("quality",2))
 viewport.msaa_3d=Viewport.MSAA_4X if quality==2 else (Viewport.MSAA_2X if quality==1 else Viewport.MSAA_DISABLED)
 viewport.use_taa=quality==2
 stage_world.environment.ssao_enabled=quality>=1
 stage_world.environment.ssil_enabled=quality>=2
 stage_world.environment.glow_enabled=quality>=1
 stage_world.sun.shadow_enabled=settings.get("shadows",true)

func deactivate() -> void:
 active=false
 viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 stage_world.process_mode=Node.PROCESS_MODE_DISABLED
 game.get_viewport().disable_3d=false
 visible=false
 set_process(false)

func _process(dt: float) -> void:
 if not active or not is_instance_valid(camera):return
 elapsed+=dt
 camera.position=base_position+Vector3(sin(elapsed*.065)*.40,sin(elapsed*.047)*.06,cos(elapsed*.065)*.24)
 camera.look_at(Vector3(-24,2.5,-2))
