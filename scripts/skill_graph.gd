extends Control

var game
var positions = {}
var edges = []
var selected_id = ""
var ancestry = []

func configure(owner_game, graph_positions: Dictionary) -> void:
	game=owner_game
	positions=graph_positions
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	edges=[]
	for node in game.Upgrades.NODES:
		for parent in node.req:edges.append([parent,node.id])
	queue_redraw()

func select(id: String) -> void:
	selected_id=id
	ancestry=[]
	collect_parents(id)
	queue_redraw()

func collect_parents(id: String) -> void:
	if ancestry.has(id):return
	ancestry.append(id)
	for parent in game.Upgrades.find(id).get("req",[]):collect_parents(parent)

func edge_points(parent: String, child: String) -> PackedVector2Array:
	var a: Vector2=positions[parent]
	var b: Vector2=positions[child]
	var direction=(b-a).normalized()
	a+=direction*35
	b-=direction*35
	var bend=clampf((b.y-a.y)*0.45,25,85)
	var result=PackedVector2Array()
	# The long cross-tree pipe prerequisite travels below the local branches.
	if parent=="eco_2" and child=="bag_4":
		var curve=Curve2D.new()
		curve.add_point(a,Vector2.ZERO,Vector2(-45,30))
		curve.add_point(Vector2(855,510),Vector2(0,-80),Vector2(-80,0))
		curve.add_point(Vector2(610,510),Vector2(80,0),Vector2(-35,0))
		curve.add_point(b,Vector2(35,40),Vector2.ZERO)
		return curve.get_baked_points()
	var p1=a+Vector2(0,bend)
	var p2=b-Vector2(0,bend)
	for i in range(33):result.append(a.bezier_interpolate(p1,p2,b,float(i)/32.0))
	return result

func _draw() -> void:
	if game==null:return
	# A faint drafting grid gives the free graph a surface, without boxing in nodes.
	for x in range(20,1290,24):
		for y in range(35,int(size.y),24):draw_circle(Vector2(x,y),0.65,Color(0.42,0.52,0.58,0.09))
	for edge in edges:
		var parent=edge[0]
		var child=edge[1]
		var path=edge_points(parent,child)
		var learned=game.owns(parent)
		var highlighted=ancestry.has(parent) and ancestry.has(child)
		var color=Color("ba8d34") if learned else Color("b1aa94")
		if highlighted:color=Color("a47722") if learned else Color("7b9e91")
		if learned or highlighted:
			draw_polyline(path,Color(color,0.09),7.0,true)
			draw_polyline(path,color,2.2 if learned else 1.7,true)
		else:
			for i in range(path.size()-1):
				if i%4<2:draw_line(path[i],path[i+1],color,1.25,true)
		if path.size()>2:
			var end=path[-1]
			var tangent=(end-path[-3]).normalized()
			var side=Vector2(-tangent.y,tangent.x)
			draw_colored_polygon(PackedVector2Array([end,end-tangent*6+side*3,end-tangent*6-side*3]),color)
