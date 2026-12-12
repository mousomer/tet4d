extends RefCounted
const Renderer = preload("res://scripts/rendering/trace_scene_renderer.gd")
const Model = preload("res://scripts/presentation/board_presentation_model.gd")
const Basis4D = preload("res://scripts/presentation/slice_basis_4d.gd")
const Orientation = preload("res://scripts/presentation/slice_local_orientation.gd")
const Profile = preload("res://scripts/presentation/presentation_profile.gd")
class BadBasis:
 extends RefCounted
 func slots(): return [1,1,3,4]
var failures: Array = []
var checks := 0
func check(value: bool, message: String):
 checks += 1
 if not value: failures.append(message)
func run() -> Array:
 var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av6/continuous_cases.json"))
 var bundle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json"))
 var policy: Dictionary = bundle.source_files["config/ui/gameplay_feedback.json"].payload
 var raw: Array = policy.endgame_release.single_slice_anchor_step
 var step := Vector3(raw[0],raw[1],raw[2])
 var model = Model.new()
 for case in corpus.cases:
  model.configure({"dimension":4,"trace_type":"live_4d","board_shape":corpus.shape},Basis4D.new(case.slots.map(func(value): return int(value)),true),Orientation.new(0.3,0.2),1.0,Vector2(500,900))
  var mapper = model.projection.mapper
  var mapped: Dictionary = mapper.decompose_continuous_point(case.point,4,step)
  check(mapped.get("ok",false),"fractional/escaped point accepted")
  check(mapped.visible_point == case.visible and mapped.layer_scalar == case.layer,"explicit signed coordinate fixture")
  var lower := clampi(floori(float(case.layer)),0,mapper.current_layer_count()-2)
  var anchor: Vector3 = mapper.slice_anchor(lower).lerp(mapper.slice_anchor(lower+1),float(case.layer)-lower)
  check(mapped.anchor.is_equal_approx(anchor),"ordered anchors interpolate/extrapolate across rows")
  check(not mapper.decompose_cell_position(case.point,4).get("ok",false),"strict cell API remains strict")
  check(model.render_continuous_point(case.point,step).world_position.is_equal_approx(model.projection.oriented_local_point(mapper.centered_local_point(case.visible))+anchor),"existing local orientation and anchors preserved")
 check(not model.render_continuous_point([NAN,0,0,0],step).get("ok",false),"nonfinite input rejects")
 model.configure({"dimension":4,"trace_type":"live_4d","board_shape":corpus.shape},Basis4D.new([1,2,3,4],true),Orientation.new(0.3,0.2),1.0,Vector2(500,900))
 var between: Array = model.render_continuous_layers([1,1,1,1.25],step).copies
 var local_point: Vector3 = model.projection.oriented_local_point(model.projection.mapper.centered_local_point([1,1,1]))
 check(between.size()==2 and is_equal_approx(between[0].weight,0.75) and is_equal_approx(between[1].weight,0.25),"fade weights follow distance to each slice")
 check(between[0].world_position.is_equal_approx(local_point+model.projection.mapper.slice_anchor(1)) and between[1].world_position.is_equal_approx(local_point+model.projection.mapper.slice_anchor(2)),"both copies sit at whole-slice anchors, never in the gap")
 check(model.render_continuous_layers([1,1,1,2.0],step).copies.size()==1,"a cell exactly on a slice is drawn once")
 var past_end: Array = model.render_continuous_layers([1,1,1,float(corpus.shape[3])-0.5],step).copies
 check(past_end.size()==1 and is_equal_approx(past_end[0].weight,0.5),"a cell leaving past the last slice fades out")
 check(model.render_continuous_layers([1,1,1,float(corpus.shape[3])+1.0],step).copies.is_empty(),"a cell beyond every slice is not drawn")
 check(not model.render_continuous_point([0,0],step).get("ok",false),"rank mismatch rejects")
 model.configure({"dimension":4,"trace_type":"live_4d","board_shape":[4,5,3,1]})
 var singleton: Dictionary = model.projection.mapper.decompose_continuous_point([1,1,1,0.5],4,step)
 var travel: Vector3 = step*model.projection.mapper.slice_stride
 travel.y += travel.x*model.projection.mapper.layer_layout.screen_row_y_per_world_x
 check(singleton.ok and singleton.anchor.is_equal_approx(model.projection.mapper.slice_anchor(0)+travel*0.5),"explicit singleton step follows layout orientation")
 model.projection.mapper.experimental_4d_view=1
 check(not model.render_continuous_point([1,1,1,0.5],step).get("ok",false),"unsupported experimental projection cancels cleanly")
 model.projection.mapper.experimental_4d_view=0
 model.projection.mapper._basis = BadBasis.new()
 check(not model.render_continuous_point([1,1,1,0.5],step).get("ok",false),"malformed basis rejects without origin fallback")
 var api = ClassDB.instantiate("Tet4DCoreApi")
 var invalid: Dictionary = policy.endgame_release.duplicate(true)
 invalid.fixed_step_seconds = 0.0
 check(not api.endgame_begin([3,3],[{"position":[1,1],"color_id":3}],invalid).ok,"invalid fixed step fails closed")
 check(not api.endgame_begin([3,3],[{"position":[1,1],"color_id":3},{"position":[1,1],"color_id":4}],policy.endgame_release).ok,"duplicate source identities reject")
 var dense: Array = []
 for x in 9:
  for y in 9:
   for z in 9:
    if dense.size()<513: dense.append({"position":[x,y,z],"color_id":3})
 check(api.endgame_begin([9,9,9],dense,policy.endgame_release).cells.size()==513,"native field retains more than512 identities")
 api.endgame_cancel()
 var tree := Engine.get_main_loop() as SceneTree
 var renderer = Renderer.new()
 tree.root.add_child(renderer)
 renderer.set_process(false)
 renderer.apply_presentation_profile(Profile.canonical_defaults().with_overrides({"accessibility.reduced_motion":false}))
 # Confinement checks run with escape disabled; escape has its own checks below.
 var confined_policy: Dictionary = policy.duplicate(true)
 confined_policy.endgame_release.retained_volume_fraction = 1.0
 confined_policy.endgame_release.minimum_escaping_fraction = 0.0
 renderer.configure_completion(confined_policy)
 for dimension in [2,3,4]:
  var shape: Array = [4,5]
  while shape.size()<dimension: shape.append(3)
  var coordinate: Array = []
  for axis in dimension: coordinate.append(1)
  var snapshot := {"dimension":dimension,"trace_type":"live_%dd"%dimension,"board_shape":shape,"locked_cells":[{"position":coordinate,"color_id":3}],"active_cells":[],"ghost_cells":[],"game_over":true}
  renderer.render_snapshot(snapshot)
  check(renderer.begin_endgame(snapshot),"actual native API begins release")
  var first: Dictionary = renderer._release_state.duplicate(true)
  for simulation_step in 60: renderer.advance_endgame(0.05)
  check(renderer._release_state.cells[0].position != first.cells[0].position,"native release moves in physical dimensions")
  check(renderer._release_state.cells[0].position.size()==dimension,"physical rank retained")
  var initial_speed := 0.0
  var final_speed := 0.0
  for axis in dimension:
   initial_speed += pow(float(first.cells[0].velocity[axis]),2)
   final_speed += pow(float(renderer._release_state.cells[0].velocity[axis]),2)
   var center: float = renderer._release_state.cells[0].position[axis]
   check(center>=0.0 and center<=float(shape[axis])-1.0,"cell extent remains inside physical game space on every axis")
  check(is_equal_approx(initial_speed,final_speed),"default release preserves speed without damping or bounce loss")
  var after: Dictionary = renderer._release_state.duplicate(true)
  renderer.render_snapshot(snapshot)
  check(renderer._release_state==after,"snapshot refresh cannot relaunch release")
  renderer._release_suspended=true
  renderer.advance_endgame(1.0)
  check(renderer._release_state==after,"suspension preserves release state")
  renderer._release_suspended=false
  check(not renderer._release_batches.is_empty(),"intact cell batches allocated")
  check(not renderer._board_batch_root.visible,"ordinary billboard halos cannot leak through release")
  var color_parts: Array = renderer._release_parts[3]
  var copies: Array = renderer._presentation.render_continuous_layers(after.cells[0].position,step).copies
  var total_weight := 0.0
  for copy in copies: total_weight += copy.weight
  check(is_equal_approx(total_weight,1.0),"slice copies of a confined cell share full opacity")
  check(copies.size()==(2 if dimension==4 else 1),"a cell between two slices is drawn in both, otherwise once")
  for index in color_parts.size():
   var batch: MultiMeshInstance3D = renderer._release_batches["3/"+str(index)]
   check(batch.multimesh.visible_instance_count==copies.size(),"one instance per slice copy")
   check(batch.multimesh.use_colors and batch.material_override.vertex_color_use_as_albedo,"release batches fade per instance on their own material copy")
   if DisplayServer.get_name()!="headless":
    for copy_index in copies.size():
     check(batch.multimesh.get_instance_transform(copy_index).is_equal_approx(Transform3D(renderer._presentation.local_render_basis(),copies[copy_index].world_position)*color_parts[index].transform),"actual GPU release transform")
     check(is_equal_approx(batch.multimesh.get_instance_color(copy_index).a,copies[copy_index].weight),"actual GPU slice fade weight")
    if dimension==4:
     renderer._slice_transition = "resize"
     renderer._draw_endgame()
     for copy_index in copies.size():
      check(is_equal_approx(batch.multimesh.get_instance_color(copy_index).a,1.0),"shrink-and-grow keeps cells opaque")
      check(batch.multimesh.get_instance_transform(copy_index).is_equal_approx(Transform3D(renderer._presentation.local_render_basis()*copies[copy_index].weight,copies[copy_index].world_position)*color_parts[index].transform),"shrink-and-grow sizes each slice copy by its weight")
     renderer._slice_transition = "fade"
     renderer._draw_endgame()
  renderer.cancel_endgame()
  check(renderer._release_state.is_empty() and renderer._release_batches.is_empty(),"restart cancels native/render field")
 _escape_policy(api, policy.endgame_release)
 await _app_terminal(policy)
 renderer.apply_presentation_profile(Profile.canonical_defaults().with_overrides({"accessibility.reduced_motion":true}))
 check(not renderer.begin_endgame({"game_over":true,"board_shape":[3,3],"locked_cells":[{"position":[1,1],"color_id":3}]}),"reduced motion retains static board")
 check(renderer._slice_transition == "fade","slice transition defaults to fade")
 renderer.apply_presentation_profile(Profile.canonical_defaults().with_overrides({"slice_set.transition":"resize"}))
 check(renderer._slice_transition == "resize","the Settings choice reaches the renderer")
 model.configure({"dimension":2,"trace_type":"live_2d","board_shape":[3,3]})
 var origin: Dictionary = model.render_continuous_point([1.0,1.0],step)
 check(origin.ok and origin.world_position.is_equal_approx(Vector3.ZERO),"world origin is a valid mapped point")
 renderer.queue_free()
 await tree.process_frame
 print("AV6 release checks: ",checks)
 return failures

func _app_terminal(policy: Dictionary) -> void:
 var tree := Engine.get_main_loop() as SceneTree
 var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
 tree.root.add_child(scene)
 await tree.process_frame
 await tree.process_frame
 var app = scene.get_node("App")
 var hud = scene.get_node("ReplayHud")
 app.set_process(false)
 app._renderer.set_process(false)
 for dimension in [2,3,4]:
  var mode := "live_%dd" % dimension
  app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
  app._start_ordinary_live_mode(mode,false,false)
  app.apply_presentation_profile(app._presentation_profile.with_overrides({"accessibility.reduced_motion":false}))
  hud._set_onboarding_visible(false)
  app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
  for attempt in 200:
   if app._live_snapshot_game_over(): break
   app._live_command(mode,"hard_drop")
  check(app._live_snapshot_game_over(),"real native game reaches terminal")
  check(not app._renderer._release_state.is_empty(),"actual terminal receipt starts release")
  var banner = hud._game_over_banner
  await tree.process_frame
  var board := hud._game_viewport_container as Control
  check(banner.visible and banner.title_text()=="GAME OVER" and banner.summary_text().begins_with("Score ") and not banner.action_text().is_empty(),"release keeps the three-row banner: title, score with clears, restart hint")
  check(banner.get_node("GameOverBannerContent").get_children().all(func(row): return row.visible),"all three banner rows stay visible during release")
  check(absf(banner.get_global_rect().get_center().x-board.get_global_rect().get_center().x)<=1.0 and absf(banner.get_global_rect().get_center().y-board.get_global_rect().get_center().y)<=1.0,"banner stays centred on the board during release")
  check(app._renderer._release_state.cells.size()==app._current_snapshot.locked_cells.size(),"release starts from every final locked identity")
  var shape: Array = app._current_snapshot.board_shape
  var volume := 1.0
  for extent in shape: volume *= float(extent)
  var confined := 0
  for cell in app._renderer._release_state.cells:
   if not cell.escaping: confined += 1
  check(float(confined) <= volume*float(policy.endgame_release.retained_volume_fraction),"confined cells stay within the configured share of board volume")
  check(confined < app._current_snapshot.locked_cells.size(),"some cells always escape")
  var hash: String = app._live_bridge.live_state_hash(dimension)
  app._renderer.advance_endgame(0.1)
  check(app._live_bridge.live_state_hash(dimension)==hash,"release cannot change native gameplay hash")
  var state: Dictionary = app._renderer._release_state.duplicate(true)
  app._refresh_live_snapshot(mode)
  check(app._renderer._release_state==state,"terminal snapshot refresh cannot relaunch")
  app._live_command(mode,"reset")
  check(app._renderer._release_state.is_empty(),"real app reset cancels release immediately")
  check(not hud._game_over_banner.visible,"restart hides the banner immediately")
 # The first-run guide freezes gravity but not the player's moves, so a game
 # can end with the guide open; that game over must still release its cells.
 app._start_ordinary_live_mode("live_2d",false,false)
 app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 hud._set_onboarding_visible(true)
 app._sync_live_feedback_suspension()
 check(hud.onboarding_suspends_live_gameplay(),"guide is open for the guided game")
 for attempt in 200:
  if app._live_snapshot_game_over(): break
  app._live_command("live_2d","hard_drop")
 check(app._live_snapshot_game_over(),"guided game reaches terminal through player moves")
 check(not app._renderer._release_state.is_empty(),"game over with the guide open starts release")
 app._process(0.0)
 check(not app._renderer._release_suspended,"guide does not freeze the release")
 hud._set_onboarding_visible(false)
 app._live_command("live_2d","reset")
 scene.queue_free()
 await tree.process_frame

func _escape_policy(api, release: Dictionary) -> void:
 var dense: Array = []
 for x in 6:
  for y in 6: dense.append({"position":[x,y],"color_id":3})
 var capped: Dictionary = release.duplicate(true)
 capped.retained_volume_fraction = 0.1
 capped.minimum_escaping_fraction = 0.0
 var state: Dictionary = api.endgame_begin([6,6],dense,capped)
 var confined: Array = state.cells.filter(func(cell): return not cell.escaping)
 check(state.ok and confined.size()==3,"a full board keeps floor(10% of volume) cells confined")
 var sparse: Dictionary = api.endgame_begin([6,6],dense.slice(0,2),capped)
 check(sparse.cells.filter(func(cell): return cell.escaping).is_empty(),"a board under the cap releases nothing without a minimum")
 capped.minimum_escaping_fraction = 0.5
 sparse = api.endgame_begin([6,6],dense.slice(0,3),capped)
 check(sparse.cells.filter(func(cell): return cell.escaping).size()==2,"the minimum escaping share rounds up")
 state = api.endgame_begin([6,6],dense,capped)
 var escaping: Array = state.cells.filter(func(cell): return cell.escaping)
 var launch: float = Vector2(escaping[0].velocity[0],escaping[0].velocity[1]).length()
 check(is_equal_approx(launch,float(release.launch_speed)*float(release.escape_speed_scale)),"escaping cells launch at the scaled speed")
 for simulation_step in 20: state = api.endgame_advance(0.05)
 var outside := false
 for cell in state.cells:
  if cell.escaping: outside = outside or cell.position[0] < 0.0 or cell.position[0] > 5.0 or cell.position[1] < 0.0 or cell.position[1] > 5.0
  else: check(cell.position[0]>=0.0 and cell.position[0]<=5.0 and cell.position[1]>=0.0 and cell.position[1]<=5.0,"confined cells stay inside the board")
 check(outside,"escaping cells pass the board planes")
 for simulation_step in 400: state = api.endgame_advance(0.05)
 check(state.ok and state.cells.size()==3,"escaped cells are retired beyond the configured distance")
 state = api.endgame_begin([6,6],dense,capped)
 var first_escaping: int = state.cells.filter(func(cell): return cell.escaping)[0].id
 var first_confined: int = state.cells.filter(func(cell): return not cell.escaping)[0].id
 state = api.endgame_retire([first_escaping,first_confined,9999])
 check(state.cells.size()==35 and state.cells.any(func(cell): return cell.id==first_confined),"only reported escaping cells are retired")
 for key in ["retained_volume_fraction","minimum_escaping_fraction","escape_speed_scale","escape_retire_distance"]:
  var broken: Dictionary = release.duplicate(true)
  broken[key] = -1.0
  check(not api.endgame_begin([6,6],dense,broken).ok,"invalid %s fails closed" % key)
 api.endgame_cancel()
