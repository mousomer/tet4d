# Live audio lifetime and abrupt shutdown · TD-E

**Disposition.** Retain the existing cancellation path. Keep the abrupt-exit
warning open for engine and device follow-up. The same warning occurs without
Tet4D. There is no evidence here for adding an exit delay, changing gameplay
timing, suppressing the Godot verifier's leak checks or growing the voice pool.

## Scope

Master 6e790e4f639b9b93ed15b8cc92cb37afd927c2cc, macOS arm64, Godot
4.7.2.stable.official.ed1daf0bf, headless Dummy audio at 44,100 Hz.
Native extension rebuilt with scripts/build_godot_tet4d_core.sh. Probes ran
against a separately imported copy and isolated HOME. These results cover
the release-line audio implementation independently of Designer changes.
No physical audio device, listening, latency or cross-platform claim.

The gameplay feedback transition contract requires immediate cancellation.
LiveFeedbackAudio.stop_all stops every player and clears its stream. Its
_exit_tree also clears cached samples and disconnects the router. A player
relinquishing its stream and the engine destroying every playback reference
are distinct observations.

## Exit experiments

Each cell counts processes reporting leaked WAV objects in eight separate
launches. Each positive run reported one AudioStreamWAV and one
AudioStreamPlaybackWAV. Completion markers and verbose logs were checked
separately from process status.

| Condition | Game | Minimal Godot project |
|---|---:|---:|
| Start playback, remove player or scene and quit after one process frame | 4/8 | 7/8 |
| Same teardown with no playback | 0/8 | 0/8 |
| Let playback finish before removal | 0/8 | 0/8 |
| Quit directly with the game scene attached | 4/8 | untested |
| Stop, remove and allow 250 ms after the frame | untested | 0/8 |

Game procedure: instantiate game_bootstrap, wait four frames, disable the
app process loop, dismiss onboarding, send focus-in and apply full volume
with mute only in the silent condition. Enter ordinary 2D and dispatch one
hard drop. Require actual player activity for audible cases and none for
muted. For completed playback wait until no voice is playing. Direct quit
calls SceneTree.quit(0), as does TraceReplayApp._quit_application. The other
cases queue the scene for deletion and await one process frame before quit.
No elapsed time threshold is proposed for product behavior.

### Minimal reproduction

Use an otherwise empty directory with a project.godot containing only
`config_version=5`. Save this as probe.gd. Set MODE to rapid, silent, finished
or drain. Run each trial in a fresh process with
`godot --headless --verbose --path . --script probe.gd --quit-after 5000`.
Require the matching DONE line and inspect verbose output for leaked instances.

```gdscript
extends SceneTree

func _initialize():
	call_deferred("exercise")

func exercise():
	var p := AudioStreamPlayer.new()
	root.add_child(p)
	p.stream = AudioStreamWAV.new()
	var bytes := PackedByteArray()
	bytes.resize(22050)
	p.stream.data = bytes
	p.stream.mix_rate = 22050
	var mode := OS.get_environment("MODE")
	if mode != "silent":
		p.play()
	if mode == "finished":
		await p.finished
	p.stop()
	p.stream = null
	p.queue_free()
	await process_frame
	if mode == "drain":
		await create_timer(0.25).timeout
	print("DONE ", mode)
	quit()
```

A second minimal run used one player for ten batches of 100 distinct WAVs.
For each start, take weak references to both stream and playback, immediately
stop and clear the stream, and yield a process frame every ten starts.
At batch boundaries 20–200 of 200 references still resolved. All ten batches
had zero remaining after 250 ms. Godot static memory at those checkpoints
was 24,235,841 bytes throughout. This establishes transient retention on this
backend. It does not identify a specific engine function or prove a universal
safe delay.

## Repeated game use

Cycle 2D, 3D and 4D ten times, fixed seed 1337, no autonomous gravity.
In each dimension use the HUD's validated setup. Drop, restart, drop, mute,
unmute, restart, drop, then enter Explorer without saving the launch view.
Require accepted commands and a playing voice per drop. Check stopped players
and cleared stream properties at setup, restart, mute, unmute and Explorer
entry. Hold only weak references to playback objects across checkpoints.
Sample after every six iterations with a 250 ms observation interval.

| Iterations | Drops | Live playback references from batch | Godot static bytes |
|---:|---:|---:|---:|
| 6 | 18 | 0 | 127,997,423 |
| 12 | 36 | 0 | 128,244,315 |
| 18 | 54 | 0 | 128,245,475 |
| 24 | 72 | 0 | 128,245,475 |
| 30 | 90 | 0 | 128,736,755 |

All 60 restarts, 30 mute/unmute cycles and 30 Explorer transitions completed
without a failed cancellation check. Each checkpoint had eight players,
11 cached samples, 3,111 nodes and 11,391 objects. After removing the scene
and allowing another 250 ms, zero original players or cached samples remained
reachable through weak references. Static usage fell to 71,449,263 bytes.
From the first to last in-scene checkpoint static usage rose by 739,332 bytes.
This whole-engine metric is neither process RSS nor audio-specific. No
sustained audio object accumulation was observed within this sample.

Recheck on an audio-enabled target and after engine upgrades. Investigate
further if playback survives normal cancellation, settled references grow
across batches or shutdown warnings recur after completed cues. The canonical
Godot teardown checks remain unchanged.
