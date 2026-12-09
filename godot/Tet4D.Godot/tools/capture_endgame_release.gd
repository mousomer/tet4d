extends SceneTree
var output := ""
var protocol: Dictionary
func _initialize():
 var args := OS.get_cmdline_user_args()
 if args.is_empty(): quit(1);return
 output=args[0]
 DirAccess.make_dir_recursive_absolute(output)
 protocol=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av6/render_acceptance.json"))
 if args.size()>1 and args[1]=="large":
  protocol.window_size=protocol.preview_window_size
  protocol.capture_every_frames=protocol.preview_capture_every_frames
 call_deferred("_run")
func _run():
 var scene=load("res://scenes/game_bootstrap.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 await process_frame
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 root.size=Vector2i(protocol.window_size[0],protocol.window_size[1])
 var app=scene.get_node("App")
 var hud=scene.get_node("ReplayHud")
 app.set_process(false)
 app._renderer.set_process(false)
 var renderer=app._renderer
 var metrics: Array = []
 for dimension in protocol.dimensions:
  var mode="live_%dd"%int(dimension)
  app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
  app._start_ordinary_live_mode(mode,false,false)
  app.apply_presentation_profile(app._presentation_profile.with_overrides({"accessibility.reduced_motion":false}))
  hud._set_onboarding_visible(false)
  app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
  for attempt in int(protocol.max_fixture_drops):
   if app._live_snapshot_game_over(): break
   app._live_command(mode,"hard_drop")
  if renderer._release_state.is_empty(): push_error("Actual native terminal failed to start release");quit(1);return
  var snapshot: Dictionary=app._current_snapshot.duplicate(true)
  var hash: String=app._live_bridge.live_state_hash(dimension)
  var directory=output.path_join(mode)
  DirAccess.make_dir_recursive_absolute(directory)
  for frame in int(protocol.capture_frames)+1:
   if frame % int(protocol.capture_every_frames)==0:
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(directory.path_join("frame_%04d.png"%frame))
   renderer.advance_endgame(float(protocol.step_seconds))
  var result={"mode":mode,"cell_count":snapshot.locked_cells.size(),"retained_cells":renderer._release_state.cells.size(),"actual_window_size":[root.size.x,root.size.y],"off_ms":[],"on_ms":[]}
  for enabled in [false,true]:
   renderer.cancel_endgame()
   if enabled: renderer.begin_endgame(snapshot)
   for warmup in int(protocol.warmup_frames): await process_frame
   var previous:=Time.get_ticks_usec()
   var started:=previous
   var samples:=0
   while (samples<int(protocol.sample_frames) or float(previous-started)/1000000.0<float(protocol.sample_min_seconds)) and float(previous-started)/1000000.0<float(protocol.sample_deadline_seconds):
    if enabled: renderer.advance_endgame(float(protocol.step_seconds))
    await process_frame
    await RenderingServer.frame_post_draw
    var now:=Time.get_ticks_usec()
    result["on_ms" if enabled else "off_ms"].append(float(now-previous)/1000.0)
    previous=now
    samples+=1
  result["native_hash_unchanged"]=app._live_bridge.live_state_hash(dimension)==hash
  result["release_batches"]=renderer._release_batches.size()
  metrics.append(result)
 var file=FileAccess.open(output.path_join("frame_metrics.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify({"godot":Engine.get_version_info(),"protocol":protocol,"results":metrics},"  ")+"\n")
 file.close()
 scene.queue_free()
 await process_frame
 quit()
