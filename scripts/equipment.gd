extends RefCounted
const Art=preload("res://scripts/scenery.gd")

static func build(game) -> void:
 var w=game.world
 if is_instance_valid(game.tool):game.tool.visible=false
 if game.tool_cache.has(game.tool_level):
  game.tool=game.tool_cache[game.tool_level].root
  game.tool_head=game.tool_cache[game.tool_level].rotor
  game.tool.visible=true
  return
 game.tool_head=null
 var root=Node3D.new()
 root.position=Vector3(.49,-.52,-1.05)
 game.camera.add_child(root)
 game.tool=root
 root.scale=Vector3.ONE*.88
 # Padded work glove, stitched navy sleeve and leather fingertips.
 var sleeve=w.capsule(Vector3(.21,-.20,.49),.13,.65,"324651",root)
 sleeve.rotation=Vector3(.88,0,-.32)
 var cuff=w.cylinder(Vector3(.09,.025,.25),.115,.10,"324651",root);cuff.rotation.x=1.0
 var seam=w.cylinder(Vector3(.08,.055,.22),.117,.022,"be8c46",root);seam.rotation.x=1.0
 Art.sphere(w,Vector3(.04,.10,.14),Vector3(.115,.15,.095),"405f6c",root)
 for finger in range(4):
  var f=w.capsule(Vector3(-.045,.20-finger*.052,.075),.035,.155,"405f6c",root)
  f.rotation.z=PI/2
  Art.sphere(w,Vector3(-.095,.20-finger*.052,.06),Vector3(.035,.032,.028),"b7a082",root)
 w.capsule(Vector3(.13,.16,.075),.043,.16,"405f6c",root).rotation.z=.8
 w.box(Vector3(.05,.11,.235),Vector3(.08,.14,.018),"b7a082",root).rotation.z=-.3
 if game.tool_level<2:
  shovel(w,root,game.tool_level)
 elif game.tool_level==2:
  blower(game,w,root)
 else:
  thermal(game,w,root)
 for mesh in root.find_children("*","MeshInstance3D",true,false):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # The hand and equipment have their own finish batches; a spinning rotor stays separate.
 Art.batch_static(root,[])
 game.tool_cache[game.tool_level]={"root":root,"rotor":game.tool_head}

static func prewarm(game) -> void:
 var active=game.tool_level
 for level in range(4):
  game.tool_level=level
  build(game)
 game.tool_level=active
 build(game)

static func shovel(w,parent: Node3D,level: int) -> void:
 var p=Node3D.new()
 parent.add_child(p)
 var pivot=Vector3(0,.10,.14)
 var handle=Art.rod(w,Vector3(0,-.20,-.28),Vector3(0,.40,.28),.033,"b7a082",p)
 for x in [-.105,.105]:Art.rod(w,Vector3(x,.31,.24),Vector3(x,.51,.36),.024,"344650",p)
 Art.rod(w,Vector3(-.105,.51,.36),Vector3(.105,.51,.36),.035,"405f6c",p)
 # A concave stamped blade with a curled upper edge and reinforced cutting strip.
 var width=.58 if level==0 else .83
 var v=PackedVector3Array();var n=PackedVector3Array()
 for x in range(16):
  for z in range(14):
   var points=[]
   for cell in [Vector2(x,z),Vector2(x+1,z),Vector2(x+1,z+1),Vector2(x,z+1)]:
    var u=(cell.x/16-.5)*width
    var t=cell.y/14
    var side_curve=pow(absf(u/(width*.5)),4)*.065
    points.append(Vector3(u,-.36+.19*pow(t,3)+side_curve,-.67+t*.49))
   for index in [0,1,2,0,2,3]:
    v.append(points[index]);n.append(Vector3(0,1,-.6*pow(float(z)/14,2)).normalized())
 var mat=w.material("687781").duplicate()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.metallic=.75;mat.roughness=.27
 Art.mesh_node(p,v,n,mat)
 for x in [-width*.5,width*.5]:Art.rod(w,Vector3(x,-.295,-.66),Vector3(x,-.12,-.18),.019,"c1cbd0",p)
 Art.rod(w,Vector3(-width*.5,-.355,-.68),Vector3(width*.5,-.355,-.68),.022,"c1cbd0",p)
 for x in [-width*.28,width*.28]:Art.rod(w,Vector3(x,-.355,-.59),Vector3(x,-.25,-.27),.012,"c1cbd0",p)
 w.box(Vector3(0,-.17,-.20),Vector3(.16,.15,.08),"344650",p)
 for x in [-.055,.055]:Art.sphere(w,Vector3(x,-.16,-.15),Vector3(.018,.018,.013),"c49b6a",p)

 # Rotate around the grip so the full curved blade is visible above the HUD.
 for piece in p.get_children():piece.position-=pivot
 p.position=pivot
 p.rotation.x=.40
 Art.batch_static(p,[])

static func blower(game,w,p: Node3D) -> void:
 # A smooth enamel motor cowling; the rounded steel throat sits below the crosshair.
 w.box(Vector3(0,-.05,-.17),Vector3(.55,.40,.61),"d78045",p)
 Art.sphere(w,Vector3(0,.10,-.15),Vector3(.28,.15,.29),"d78045",p)
 w.box(Vector3(0,-.20,-.48),Vector3(.72,.30,.25),"344650",p)
 w.box(Vector3(0,-.34,-.5),Vector3(.76,.045,.28),"c1cbd0",p)
 for x in [-.36,.36]:w.box(Vector3(x,-.18,-.5),Vector3(.045,.36,.27),"d78045",p)
 for x in [-.29,.29]:Art.rod(w,Vector3(x,-.1,-.25),Vector3(x,.28,.19),.03,"344650",p)
 Art.rod(w,Vector3(-.29,.28,.19),Vector3(.29,.28,.19),.045,"405f6c",p)
 var rotor=Node3D.new();rotor.position=Vector3(0,-.18,-.60);p.add_child(rotor);game.tool_head=rotor
 var core=w.cylinder(Vector3.ZERO,.06,.61,"687781",rotor);core.rotation.z=PI/2
 for i in range(8):
  var x=-.27+i*.078
  var blade=w.box(Vector3(x,0,0),Vector3(.06,.23,.045),"c1cbd0",rotor);blade.rotation.x=i*.8
 for x in [-.20,-.12,-.04,.04,.12,.20]:w.box(Vector3(x,.16,-.13),Vector3(.035,.012,.22),"273b46",p)
 var gauge=w.cylinder(Vector3(.13,.13,.15),.075,.025,"d3c6a6",p);gauge.rotation.x=PI/2
 w.box(Vector3(.13,.15,.17),Vector3(.015,.05,.012),"a73c32",p).rotation.z=-.4
 for x in [-.20,.20]:Art.sphere(w,Vector3(x,.10,.14),Vector3(.02,.02,.013),"c49b6a",p)
 # Discharge chute and an easy-to-read safety stripe.
 var pipe=w.cylinder(Vector3(-.18,.28,-.28),.09,.32,"344650",p);pipe.rotation.z=-.15
 w.box(Vector3(0,.07,.16),Vector3(.24,.08,.03),"d3c6a6",p)

static func thermal(game,w,p: Node3D) -> void:
 w.box(Vector3(0,0,-.12),Vector3(.40,.34,.60),"50787a",p)
 Art.sphere(w,Vector3(0,.12,-.12),Vector3(.20,.11,.28),"50787a",p)
 var tube=w.cylinder(Vector3(0,-.015,-.53),.145,.42,"d5ad6c",p);tube.rotation.x=PI/2
 for z in [-.39,-.52,-.66]:
  var collar=Art.ring(w,Vector3(0,-.015,z),.13,.165,"687781",p);collar.rotation.x=PI/2
 var aperture=w.cylinder(Vector3(0,-.015,-.76),.12,.035,"ffcc85",p);aperture.rotation.x=PI/2;aperture.material_override=w.material("ffcc85",true)
 for x in [-.08,0,.08]:w.box(Vector3(x,-.015,-.785),Vector3(.015,.20,.018),"344650",p)
 for x in [-.13,-.065,0,.065,.13]:w.box(Vector3(x,.17,-.09),Vector3(.025,.015,.21),"273b46",p)
 Art.rod(w,Vector3(-.22,-.08,-.25),Vector3(-.22,.25,.12),.028,"344650",p)
 Art.rod(w,Vector3(-.22,.25,.12),Vector3(.22,.25,.12),.04,"405f6c",p)
 var dial=w.cylinder(Vector3(.21,.03,.04),.07,.04,"c49b6a",p);dial.rotation.z=PI/2
 w.box(Vector3(0,.01,.195),Vector3(.23,.13,.02),"273b46",p)
 for x in [-.07,0,.07]:w.box(Vector3(x,.01,.21),Vector3(.035,.07,.012),"ffdc99",p,true)
