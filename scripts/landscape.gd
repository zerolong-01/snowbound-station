extends RefCounted

# Authored valley, infrastructure and mixed tree silhouettes. The playable snow
# lives in world.gd and never uses this scenery's random generator.
const NORTH_PROFILE=[Vector2(-200,17),Vector2(-157,26),Vector2(-124,22),Vector2(-94,34),Vector2(-61,25),Vector2(-30,29),Vector2(8,21),Vector2(43,35),Vector2(77,27),Vector2(111,31),Vector2(148,23),Vector2(200,18)]
const WEST_PROFILE=[Vector2(-200,19),Vector2(-147,29),Vector2(-105,24),Vector2(-62,33),Vector2(-23,22),Vector2(15,26),Vector2(57,32),Vector2(95,24),Vector2(150,28),Vector2(200,18)]

static func profile_at(points: Array,position: float) -> float:
 for i in range(points.size()-1):
  if position<=points[i+1].x:
   var u=clampf((position-points[i].x)/(points[i+1].x-points[i].x),0,1)
   return lerpf(points[i].y,points[i+1].y,u)
 return points[-1].y

static func height(x: float,z: float) -> float:
 # Continuous, asymmetric crests keep the horizon low; no isolated cone peaks.
 var north_z=-116+sin(x*.023)*10
 var west_x=-116+sin(z*.019+.8)*11
 var east_x=127+sin(z*.027)*8
 var north=profile_at(NORTH_PROFILE,x)*maxf(0,1-absf(z-north_z)/49)
 var west=profile_at(WEST_PROFILE,z)*maxf(0,1-absf(x-west_x)/52)
 var east=profile_at(WEST_PROFILE,-z)*.88*maxf(0,1-absf(x-east_x)/48)
 var south=(18+sin(x*.027)*4)*maxf(0,1-absf(z-132)/60)
 var edge=smoothstep(58.0,85.0,maxf(absf(x),absf(z)*1.15))
 var folds=(sin(x*.13+z*.045)+sin(x*.043-z*.11))*.65
 var h=(maxf(maxf(north,west),maxf(east,south))+folds)*edge
 var track_cut=exp(-pow((z-8)/6.8,4))*(1-smoothstep(60.0,72.0,absf(x)))
 return maxf(0,h*(1-track_cut))

static func build(w) -> void:
 var vertices=PackedVector3Array();var normals=PackedVector3Array()
 for x in range(-200,200,4):
  for z in range(-190,190,4):
   if abs(x)<58 and abs(z)<41:continue
   var points=[]
   for p in [Vector2(x,z),Vector2(x+4,z),Vector2(x+4,z+4),Vector2(x,z+4)]:points.append(Vector3(p.x,height(p.x,p.y),p.y))
   for index in [0,1,2,0,2,3]:
    var p: Vector3=points[index]
    var dx=(height(p.x+.3,p.z)-height(p.x-.3,p.z))/.6
    var dz=(height(p.x,p.z+.3)-height(p.x,p.z-.3))/.6
    vertices.append(p);normals.append(Vector3(-dx,1,-dz).normalized())
 var mat=ShaderMaterial.new();mat.shader=preload("res://assets/alpine.gdshader")
 var terrain=w.Scenery.mesh_node(w,vertices,normals,mat);terrain.name="AlpineRidges"
 var random=RandomNumberGenerator.new();random.seed=705811
 var clusters=[Vector4(-48,-28,18,15),Vector4(12,-45,24,13),Vector4(48,-26,14,20),Vector4(-48,34,19,15),Vector4(51,36,16,19)]
 var counts=[100,38,36,22]
 for variant in range(4):
  var instances=MultiMesh.new()
  instances.transform_format=MultiMesh.TRANSFORM_3D
  instances.mesh=tree_mesh(variant)
  instances.instance_count=counts[variant]
  for i in range(counts[variant]):
   var cluster: Vector4=clusters[(i+variant*2)%clusters.size()]
   var p=Vector3(cluster.x+random.randf_range(-cluster.z,cluster.z),0,cluster.y+random.randf_range(-cluster.w,cluster.w))
   # Leave sight lines and the real rail corridor open.
   if abs(p.z-8)<7:p.z+=12 if p.z>8 else -12
   if abs(p.x)<58 and p.z>-41 and p.z<41:
    if abs(p.x)/58.0>abs(p.z)/41.0:p.x=signf(p.x)*(60+random.randf_range(0,5))
    else:p.z=signf(p.z)*(43+random.randf_range(0,5))
   p.y=height(p.x,p.z)-.05
   var scale=random.randf_range(.72,1.34)
   instances.set_instance_transform(i,Transform3D(Basis(Vector3.UP,random.randf_range(0,TAU)).scaled(Vector3(scale,scale*random.randf_range(.86,1.16),scale)),p))
  var forest=MultiMeshInstance3D.new();forest.multimesh=instances
  forest.name="SnowFirForest" if variant==0 else "ForestVariant_"+str(variant)
  forest.set_meta("scenery_tree_group",true)
  w.add_child(forest)
 # Place a few angular rock outcrops where the valley meets the railway cutting.
 for i in range(18):
  var x=random.randf_range(-58,58)
  var z=(random.randf_range(42,48) if i%2==0 else random.randf_range(-48,-42))
  var rock=rock_mesh(random)
  rock.position=Vector3(x,height(x,z)-.15,z)
  rock.scale=Vector3.ONE*random.randf_range(.7,1.8)
  w.add_child(rock)
 infrastructure(w)

static func add_triangle(v: PackedVector3Array,n: PackedVector3Array,c: PackedColorArray,a: Vector3,b: Vector3,d: Vector3,color: Color) -> void:
 var normal=-(b-a).cross(d-a).normalized()
 for point in [a,b,d]:v.append(point);n.append(normal);c.append(color)

static func add_rod(v: PackedVector3Array,n: PackedVector3Array,c: PackedColorArray,a: Vector3,b: Vector3,radius: float,color: Color) -> void:
 var axis=(b-a).normalized()
 var u=axis.cross(Vector3.RIGHT if absf(axis.x)<.8 else Vector3.FORWARD).normalized()
 var side=axis.cross(u)
 for i in range(6):
  var r0=(u*cos(i*TAU/6)+side*sin(i*TAU/6))*radius
  var r1=(u*cos((i+1)*TAU/6)+side*sin((i+1)*TAU/6))*radius
  add_triangle(v,n,c,a+r0,a+r1,b+r1,color)
  add_triangle(v,n,c,a+r0,b+r1,b+r0,color)

static func tree_mesh(variant: int) -> ArrayMesh:
 var v=PackedVector3Array();var n=PackedVector3Array();var c=PackedColorArray()
 var random=RandomNumberGenerator.new();random.seed=1397+variant*371
 var tall=8.4+variant*.65
 var trunk_color=Color("594f45")
 var foliage=[Color("347b66"),Color("418670"),Color("377a66")][variant%3]
 var snow=Color("e5f1eb")
 add_rod(v,n,c,Vector3.ZERO,Vector3(.11,tall,0),.105,trunk_color)
 var levels=11 if variant!=3 else 9
 for layer in range(levels):
  var y=1.0+layer*(tall-1.4)/levels
  var radius=(1-float(layer)/levels)*(1.9 if variant!=1 else 1.45)+.15
  var branches=5 if variant!=2 else 4
  for j in range(branches):
   var a=j*TAU/branches+layer*2.399+random.randf_range(-.16,.16)
   var length=radius*random.randf_range(.65,1.12)
   var direction=Vector3(cos(a),0,sin(a));var side=Vector3(-sin(a),0,cos(a))
   var root=Vector3(.03,y+.25,0)
   var end=direction*length+Vector3(0,y-random.randf_range(.02,.35),0)
   add_rod(v,n,c,root,end,.025 if variant!=3 else .018,trunk_color)
   if variant==3:
    var fork=root.lerp(end,.62)
    add_rod(v,n,c,fork,end+side*.32+Vector3(0,.17,0),.012,trunk_color)
    add_rod(v,n,c,fork,end-side*.25+Vector3(0,.12,0),.012,trunk_color)
    continue
   var left=root.lerp(end,.66)+side*length*.27-Vector3.UP*.12
   var right=root.lerp(end,.70)-side*length*.24-Vector3.UP*.10
   var crest=root.lerp(end,.53)+Vector3.UP*.12
   var shade=foliage*Color(random.randf_range(.86,1.10),random.randf_range(.94,1.08),1,1)
   add_triangle(v,n,c,root,left,crest,shade)
   add_triangle(v,n,c,left,end,crest,shade)
   add_triangle(v,n,c,end,right,crest,shade)
   add_triangle(v,n,c,right,root,crest,shade)
   # Thin, broken snow caps follow boughs; the dark needles remain visible.
   if random.randf()>.16:
    var cap_root=root.lerp(crest,.28)+Vector3.UP*.045
    var cap_tip=end.lerp(crest,.26)+Vector3.UP*.045
    var cap_width=length*random.randf_range(.075,.15)
    add_triangle(v,n,c,cap_root,crest+side*cap_width+Vector3.UP*.045,cap_tip,snow)
    add_triangle(v,n,c,cap_root,cap_tip,crest-side*cap_width+Vector3.UP*.045,snow)
 if variant!=3:
  var tip=Vector3(.11,tall+.12,0)
  for j in range(5):
   var a=j*TAU/5
   var left=Vector3(cos(a)*.19,tall-.58,sin(a)*.19)
   var right=Vector3(cos(a+TAU/5)*.19,tall-.58,sin(a+TAU/5)*.19)
   add_triangle(v,n,c,left,right,tip,foliage)
 var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=n;arrays[Mesh.ARRAY_COLOR]=c
 var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var mat=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.91;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.surface_set_material(0,mat)
 return mesh

static func rock_mesh(random: RandomNumberGenerator) -> MeshInstance3D:
 var v=PackedVector3Array();var n=PackedVector3Array();var c=PackedColorArray()
 var rings=[]
 for row in range(3):
  var band=[]
  for j in range(9):
   var a=j*TAU/8
   var radius=[1.1,1.0,.43][row]*(1+sin(a*3+row)*.12)
   band.append(Vector3(cos(a)*radius,[0,.6,1.18][row]+random.randf_range(-.10,.10),sin(a)*radius*.8))
  rings.append(band)
 for row in range(2):
  for j in range(8):
   var color=Color("6b818c") if row==0 else Color("c6d9e1")
   add_triangle(v,n,c,rings[row][j],rings[row][j+1],rings[row+1][j+1],color)
   add_triangle(v,n,c,rings[row][j],rings[row+1][j+1],rings[row+1][j],color)
 for j in range(8):add_triangle(v,n,c,rings[2][j],rings[2][j+1],Vector3(0,1.23,0),Color("d0dfe6"))
 var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=n;arrays[Mesh.ARRAY_COLOR]=c
 var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var mat=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.92
 var result=MeshInstance3D.new();result.mesh=mesh;result.material_override=mat
 return result

static func infrastructure(w) -> void:
 # A water tower and telegraph line give the scene the history of a railway yard.
 var tower=Vector3(-30,0,-5)
 for dx in [-.95,.95]:
  for dz in [-.95,.95]:
   w.Scenery.rod(w,tower+Vector3(dx,0,dz),tower+Vector3(dx,6.9,dz),.10,"846f5f",w)
 for side in [-1,1]:
  for y in [1.3,3.7]:
   w.Scenery.rod(w,tower+Vector3(-.95,y,side*.95),tower+Vector3(.95,y+2.3,side*.95),.065,"846f5f",w)
   w.Scenery.rod(w,tower+Vector3(.95,y,side*.95),tower+Vector3(-.95,y+2.3,side*.95),.065,"846f5f",w)
 w.cylinder(tower+Vector3(0,7.7,0),1.55,2.25,"ac8a6d")
 for y in [6.68,7.55,8.65]:w.Scenery.ring(w,tower+Vector3(0,y,0),1.53,1.59,"344650",w)
 w.cylinder(tower+Vector3(0,9.0,0),1.8,.55,"364f58",w,.18)
 w.Scenery.sphere(w,tower+Vector3(0,9.16,0),Vector3(1.74,.24,1.74),"eff5f3",w)
 for dx in [-.24,.24]:w.Scenery.rod(w,tower+Vector3(dx,.3,1.62),tower+Vector3(dx,8.6,1.62),.025,"687781",w)
 for rung in range(22):w.Scenery.rod(w,tower+Vector3(-.24,.45+rung*.36,1.62),tower+Vector3(.24,.45+rung*.36,1.62),.02,"687781",w)
 w.sign_text("SN 07",tower+Vector3(0,7.75,1.57),31,Color("ded3b8"))
 var poles=[-66,-47,-29,30,48,67]
 for x in poles:
  w.cylinder(Vector3(x,3.6,13.6),.10,7.2,"846f5f")
  w.box(Vector3(x,6.8,13.6),Vector3(.16,.18,2.15),"846f5f")
  for dz in [-.8,0,.8]:w.cylinder(Vector3(x,7.02,13.6+dz),.065,.25,"91b5bd")
 for i in range(poles.size()-1):
  for dz in [-.8,.8]:
   for segment in range(12):
    var u=segment/12.0;var v=(segment+1)/12.0
    var a=Vector3(lerpf(poles[i],poles[i+1],u),7.1-sin(u*PI)*.65,13.6+dz)
    var b=Vector3(lerpf(poles[i],poles[i+1],v),7.1-sin(v*PI)*.65,13.6+dz)
    w.Scenery.rod(w,a,b,.013,"273b46",w)
 for side in [-1,1]:
  var center=side*65
  w.box(Vector3(center,.02,8),Vector3(12,.22,4.25),"74838a")
  for x in range(60,71,2):w.box(Vector3(x*side,.20,8),Vector3(.3,.24,3.7),"846f5f")
  for z in [6.85,9.15]:w.box(Vector3(center,.38,z),Vector3(12,.17,.17),"687781")
  tunnel(w,side*63)

static func tunnel(w,x: float) -> void:
 var parent=Node3D.new();parent.name="RailTunnelWest" if x<0 else "RailTunnelEast"
 parent.position=Vector3(x,0,8);w.add_child(parent)
 w.box(Vector3(0,2,0),Vector3(1.6,4.0,8.6),"687781",parent)
 # Dark inset and separate arch stones read as a real opening in the cut.
 var inset=w.cylinder(Vector3(.84 if x<0 else -.84,2.5,0),3.45,.06,"152933",parent)
 inset.rotation.z=PI/2
 w.box(Vector3(.9 if x<0 else -.9,1.3,0),Vector3(.08,2.6,6.9),"152933",parent)
 for side in [-1,1]:w.box(Vector3(.92 if x<0 else -.92,1.3,side*3.65),Vector3(.45,2.6,.64),"889ca5",parent)
 for i in range(13):
  var angle=i*PI/12
  var block=w.box(Vector3(.94 if x<0 else -.94,2.5+sin(angle)*3.65,cos(angle)*3.65),Vector3(.5,.64,.75),"889ca5",parent)
  block.rotation.x=angle
 w.Scenery.batch_static(parent,[])
