extends SceneTree
func _initialize() -> void:call_deferred("run")
func shared_gap(w) -> float:
 var seen={};var gap=0.0
 for key in w.snow_chunks:
  var arrays=w.snow_chunks[key].get("arrays",[])
  if arrays.is_empty():continue
  var bounds=w.snow_chunk_bounds(key);var columns=bounds.size.x+1
  for row in range(bounds.size.y+1):
   for column in range(columns):
    if row!=0 and row!=bounds.size.y and column!=0 and column!=columns-1:continue
    var p=arrays[Mesh.ARRAY_VERTEX][row*columns+column]
    var point=Vector2i(roundi(p.x*10000),roundi(p.z*10000))
    if seen.has(point):gap=maxf(gap,absf(seen[point]-p.y))
    else:seen[point]=p.y
 return gap
func run() -> void:
 var g=load("res://scripts/main.gd").new();root.add_child(g);g.test_mode=true;g.set_process(false);g.story.set_process(false)
 var w=g.world;var valid=ProjectSettings.get_setting("application/config/version")=="0.14.0"
 var total_vertices=0;var triangles=0;var curved_edges=0;var normals_ok=true
 var shared={};var seam_matches=0;var seams_ok=true;var query_ok=true
 for key in w.snow_chunks:
  var chunk=w.snow_chunks[key]
  if chunk.node.mesh.get_surface_count()==0:continue
  var arrays=chunk.node.mesh.surface_get_arrays(0)
  var bounds=w.snow_chunk_bounds(key);var base_vertices=(bounds.size.x+1)*(bounds.size.y+1)
  total_vertices+=arrays[Mesh.ARRAY_VERTEX].size();triangles+=arrays[Mesh.ARRAY_INDEX].size()/3
  for i in range(arrays[Mesh.ARRAY_VERTEX].size()):
   var p: Vector3=arrays[Mesh.ARRAY_VERTEX][i];var n: Vector3=arrays[Mesh.ARRAY_NORMAL][i]
   normals_ok=normals_ok and p.is_finite() and n.is_finite() and absf(n.length()-1)<.001
   if i<base_vertices:
    if i%37==0:query_ok=query_ok and absf(w.get_snow_height(p)-p.y)<.0001
    var position_key=Vector2i(roundi(p.x*10000),roundi(p.z*10000))
    if shared.has(position_key):
     seam_matches+=1;seams_ok=seams_ok and shared[position_key].distance_to(n)<.001
    else:shared[position_key]=n
   if is_equal_approx(p.y,w.SNOW_GROUND) and (absf(fposmod(p.x+25.8,.2))>.001 and absf(fposmod(p.x+25.8,.2)-.2)>.001):curved_edges+=1
 valid=valid and normals_ok and curved_edges>50 and triangles>30000 and seams_ok and query_ok and seam_matches>100
 var center=Vector3(5.4,0,9.6);var h=.001
 var left=(w.get_snow_height(center)-w.get_snow_height(center-Vector3(h,0,0)))/h
 var right=(w.get_snow_height(center+Vector3(h,0,0))-w.get_snow_height(center))/h
 valid=valid and absf(left-right)<.02
 var initial_ms=w.snow_last_rebuild_ms
 var old_progress=g.progress_data().health.duplicate();g.bag=0;g.stats.remote_full=1
 var removed=g.clear_at(Vector3(13,0,8),1.45,100)
 var chunks=w.dirty_chunks.size();w._rebuild_snow_surface(2)
 var partial_gap=shared_gap(w)
 valid=valid and partial_gap<.0001
 w._rebuild_snow_surface()
 valid=valid and removed>0 and chunks<12 and not w.snow_dirty
 var local_ms=w.snow_last_rebuild_ms
 for tile in w.snow:w.update_tile(tile)
 var pending=w.dirty_chunks.duplicate();var batches=0;var budget_ok=true
 while not pending.is_empty() and batches<120:
  w.update_tile(w.snow[0])
  var before=w.dirty_chunks.keys();w._rebuild_snow_surface(2)
  budget_ok=budget_ok and w.snow_last_rebuilt_chunks<=2
  for key in before:
   if not w.dirty_chunks.has(key):pending.erase(key)
  batches+=1
 valid=valid and budget_ok and pending.is_empty()
 var old=g.progress_data();old.health=old.health.slice(0,w.LEGACY_SNOW_COUNT)
 for i in range(old.health.size()):old.health[i]=w.snow[i].max*.7
 old.coins=873;old.purchased=["tool_1","work_1","bag_1"];old.tool_level=1;old.bag_level=1
 old.erase("map_version");g.apply_progress(old)
 valid=valid and w.snow.size()==4526 and absf(g.goal_progress()-.3)<.00001 and g.coins==873 and g.purchased.size()==3
 valid=valid and g.player.scale==Vector3.ONE and w.npc.scale==Vector3.ONE and not w.is_blocked(Vector3(47,0,27))
 print("EXPANDED_MAP version=",ProjectSettings.get_setting("application/config/version")," cells=",w.snow.size()," legacy_cells=",w.LEGACY_SNOW_COUNT," work=",w.total_mass," migration_progress=",g.goal_progress()," wallet=",g.coins," valid=",valid)
 print("SNOW_GEOMETRY vertices=",total_vertices," triangles=",triangles," curved_edges=",curved_edges," seam_matches=",seam_matches," query_matches=",query_ok," initial_ms=",initial_ms," local_ms=",local_ms," chunks=",chunks," budget_batches=",batches," budget_drained=",pending.is_empty()," partial_gap=",partial_gap," slope_delta=",absf(left-right)," valid=",valid)
 g.suspended=true;g.audio.shutdown();g.queue_free();await process_frame
 quit(0 if valid else 1)
