extends Node3D
const Overlay=preload("res://scripts/feedback_overlay.gd")
var game
var overlay
var chunks: MultiMeshInstance3D
var motes=[]
var cursor=0
var random=RandomNumberGenerator.new()
var work_time=0.0
var melt_time=0.0
var impact_cooldown=0.0
var gain_cooldown=0.0
var transfer_cooldown=0.0
var gathered_pending=0.0
var earned_pending=0.0
var gain_origin=Vector3.ZERO
var recoil=0.0
var trauma=0.0
var phase=0.0
var last_target=Vector3.ZERO
var furnace_light: OmniLight3D
var furnace: MeshInstance3D
var steam: CPUParticles3D
var heat_steam: CPUParticles3D
var event_counts={"collect":0,"melter":0,"remote":0,"income":0}
const POOL_SIZE=72

func _ready() -> void:
 random.seed=80744
 overlay=Overlay.new();overlay.game=game;game.ui.hud.add_child(overlay)
 var mesh=SphereMesh.new();mesh.radius=.027;mesh.height=.042;mesh.radial_segments=8;mesh.rings=4
 var instances=MultiMesh.new();instances.transform_format=MultiMesh.TRANSFORM_3D
 instances.use_colors=true;instances.mesh=mesh;instances.instance_count=POOL_SIZE
 chunks=MultiMeshInstance3D.new();chunks.multimesh=instances
 var mat=StandardMaterial3D.new();mat.albedo_color=Color("e5f5fc");mat.roughness=.5;mat.vertex_color_use_as_albedo=true
 chunks.material_override=mat;chunks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(chunks)
 for i in range(POOL_SIZE):
  motes.append({"life":0.0,"duration":.4,"a":Vector3.ZERO,"b":Vector3.ZERO,"c":Vector3.ZERO,"scale":1.0,"warm":false})
  chunks.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO))
 furnace_light=OmniLight3D.new();furnace_light.position=Vector3(9,1.8,-1.15);furnace_light.light_color=Color("ffc17a");furnace_light.light_energy=0;furnace_light.omni_range=4.5;add_child(furnace_light)
 furnace=MeshInstance3D.new();var quad=QuadMesh.new();quad.size=Vector2(1.65,.80)
 furnace.mesh=quad;furnace.position=Vector3(9,1.12,-1.49)
 var fire=ShaderMaterial.new();fire.shader=preload("res://assets/furnace.gdshader");furnace.material_override=fire
 add_child(furnace)
 steam=CPUParticles3D.new();steam.position=Vector3(10,4,-3.5)
 steam.amount=24;steam.lifetime=1.5;steam.direction=Vector3.UP;steam.spread=18;steam.gravity=Vector3(-.15,.17,0)
 steam.initial_velocity_min=.4;steam.initial_velocity_max=.8;steam.scale_amount_min=.14;steam.scale_amount_max=.46
 var puff=QuadMesh.new();puff.size=Vector2.ONE;steam.mesh=puff
 steam.material_override=game.world.Scenery.soft_particle_material(Color("d2e5ed"),.24)
 var fade=Gradient.new();fade.colors=PackedColorArray([Color(1,1,1,.9),Color(1,1,1,0)])
 steam.color_ramp=fade;steam.emitting=false;steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(steam)
 heat_steam=CPUParticles3D.new();heat_steam.amount=18;heat_steam.lifetime=.6
 heat_steam.direction=Vector3.UP;heat_steam.spread=28;heat_steam.gravity=Vector3(.1,.4,0)
 heat_steam.initial_velocity_min=.15;heat_steam.initial_velocity_max=.4
 heat_steam.scale_amount_min=.08;heat_steam.scale_amount_max=.26
 heat_steam.mesh=puff;heat_steam.material_override=steam.material_override;heat_steam.color_ramp=fade
 heat_steam.local_coords=false;heat_steam.emitting=false
 heat_steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(heat_steam)

func emit_flow(start: Vector3,end: Vector3,amount: int,warm=false) -> void:
 for i in range(amount):
  var mote=motes[cursor];cursor=(cursor+1)%POOL_SIZE
  mote.life=random.randf_range(.28,.48);mote.duration=mote.life
  mote.a=start+Vector3(random.randf_range(-.18,.18),random.randf_range(0,.12),random.randf_range(-.18,.18))
  mote.b=(start+end)*.5+Vector3(random.randf_range(-.28,.28),random.randf_range(.5,1.0),random.randf_range(-.28,.28))
  mote.c=end;mote.scale=random.randf_range(.45,1.15);mote.warm=warm

func collect(mass: float,target: Vector3,dt: float) -> void:
 if mass<=0:return
 work_time=.16;gathered_pending+=mass;last_target=target
 if impact_cooldown>0:return
 var interval=[.60,.52,.26,.32][game.tool_level]
 impact_cooldown=interval
 event_counts.collect+=1
 recoil=1.0;trauma=maxf(trauma,.7 if game.tool_level<2 else .35)
 var chest=game.camera.global_position-Vector3.UP*.55+game.camera.global_basis.x*.25
 emit_flow(target+Vector3.UP*.10,chest,10 if game.tool_level<2 else 14,game.tool_level==3)
 game.world.burst(target+Vector3.UP*.12,"f6ddad" if game.tool_level==3 else "e9f3fa",7)
 if game.tool_level<2:game.audio.play("shovel",-13)
 elif game.tool_level==3:game.audio.play("pickup",-28)
 else:game.audio.play("crunch",-26)
 if not game.camera.is_position_behind(target):overlay.collect(gathered_pending,game.camera.unproject_position(target),game.tool_level==3)
 gathered_pending=0
 if game.using_controller and not Input.get_connected_joypads().is_empty():Input.start_joy_vibration(Input.get_connected_joypads()[0],.10,.16,.055)

func deposited(mass: float,earned: float,source: String) -> void:
 if mass<=0:return
 if source=="melter":
  if melt_time<=0:game.audio.play("pour",-10)
  melt_time=.20;event_counts.melter+=1
  if transfer_cooldown<=0:
   transfer_cooldown=.09
   emit_flow(game.player.global_position+Vector3(0,1.1,0),Vector3(9,2.52,-3),5,false)
 else:event_counts.remote+=1
 overlay.bag_pulse=maxf(overlay.bag_pulse,.65)

func income(amount: float,source: String,origin: Vector3) -> void:
 if amount<=0:return
 earned_pending+=amount;gain_origin=origin;event_counts.income+=1

func flush_income() -> void:
 if earned_pending<=0:return
 var origin=game.ui.bag_label.global_position
 if gain_origin!=Vector3.ZERO and not game.camera.is_position_behind(gain_origin):origin=game.camera.unproject_position(gain_origin)
 origin=Vector2(clampf(origin.x,60,game.ui.root.size.x-60),clampf(origin.y,140,game.ui.root.size.y-100))
 overlay.gain(earned_pending,origin)
 game.audio.play("coin",-12)
 earned_pending=0;gain_cooldown=.32

func reset() -> void:
 work_time=0;melt_time=0;recoil=0;trauma=0;earned_pending=0;gathered_pending=0
 impact_cooldown=0;gain_cooldown=0;transfer_cooldown=0
 if is_instance_valid(overlay):overlay.reset()
 if is_instance_valid(steam):steam.emitting=false
 if is_instance_valid(heat_steam):heat_steam.emitting=false
 for i in range(motes.size()):
  motes[i].life=0
  chunks.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO))
 if is_instance_valid(furnace_light):furnace_light.light_energy=0
 if is_instance_valid(furnace):furnace.material_override.set_shader_parameter("activity",0.0)

func _process(dt: float) -> void:
 phase+=dt
 work_time=maxf(0,work_time-dt);melt_time=maxf(0,melt_time-dt)
 impact_cooldown=maxf(0,impact_cooldown-dt);gain_cooldown=maxf(0,gain_cooldown-dt);transfer_cooldown=maxf(0,transfer_cooldown-dt)
 var active=game.started and not game.suspended and not game.cinematic
 game.audio.set_activity(game.tool_level,active and work_time>0,active and melt_time>0,dt)
 if earned_pending>0 and gain_cooldown<=0 and active:flush_income()
 var heat=1.0 if active and melt_time>0 else 0.0
 furnace_light.light_energy=lerpf(furnace_light.light_energy,heat*(1.7+sin(phase*18)*.12),minf(1,dt*12))
 furnace.material_override.set_shader_parameter("activity",clampf(furnace_light.light_energy/1.7,0,1))
 steam.emitting=heat>0
 heat_steam.global_position=last_target+Vector3.UP*.10
 heat_steam.emitting=active and work_time>0 and game.tool_level==3
 for i in range(motes.size()):
  var mote=motes[i]
  if mote.life<=0:continue
  mote.life=maxf(0,mote.life-dt)
  var u=1-mote.life/mote.duration
  var position=mote.a.lerp(mote.b,u).lerp(mote.b.lerp(mote.c,u),u)
  var scale=mote.scale*sin(PI*u)*(.55 if mote.warm else 1.0)
  chunks.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3(1,1,0).normalized(),u*4).scaled(Vector3.ONE*scale),position))
  chunks.multimesh.set_instance_color(i,Color("ffe4b6") if mote.warm else Color("eaf5fc"))
 recoil=maxf(0,recoil-dt*7)
 trauma=maxf(0,trauma-dt*7)
 if active:
  game.tool.rotation=Vector3(sin(game.work_phase)*.075-recoil*.16,recoil*.025,recoil*.035)
  game.tool.position=Vector3(.49+recoil*.025,-.52-absf(sin(game.work_phase))*.045-recoil*.025,-1.05+recoil*.065)
  if game.settings.get("camera_motion",true):
   game.camera.position=Vector3(sin(phase*89)*trauma*.012,2+cos(phase*101)*trauma*.009,0)
   game.camera.rotation.z=sin(phase*82)*trauma*.0035
  else:game.camera.position=Vector3(0,2,0);game.camera.rotation.z=0
 elif trauma<=0:
  game.camera.position=Vector3(0,2,0);game.camera.rotation.z=0
