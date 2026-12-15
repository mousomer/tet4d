# TD foundation review

Role: audit
Status: reference
Source of truth: none
Supersedes: none

Review against post_010_technical_debt.md at 91db15b3. The application and
HUD mix several domains. Inventory references with file and line provenance
before assigning owners. Include global class names, loads, scene and resource
references. Report unresolved expressions separately. No production edge,
semantic owner, dependency exemption or acceptance rule changes here.

## C1 · Proposed boundaries for owner review

Reproduce at the planning tree with the scanner from this PR. Run
`python scripts/godot_dependencies.py` from the root with the governed
interpreter. Each TSV row identifies source, line, mechanism and target.
Deduplicate columns 1, 3 and 4 for mechanism counts. Omit unresolved rows
and collapse parallel edges for reachability and strongly connected components.

| Observation | Result |
|---|---|
| Literal preloads | 237 pairs including one shader, reproducing TD-A's 236 script edges |
| Global class identifiers | 49 pairs, some overlapping explicit preloads |
| Literal load and external resources | One load (platform profile self-reference), six resource edges |
| Combined directed pairs | 267. Each bootstrap reaches 114 other paths through the same trace_replay scene |
| Multi-file cycles | One component of four scripts under scripts/traces |
| Unresolved load expressions | Three. App selection.load reads configuration, presentation_profile loads its own SCRIPT_PATH, replay_visuals loads a variable theme |

The historical cycle was inside Diagnostics. The dispatcher selected topology,
gameplay or endgame and each family called helpers on the dispatcher.

The current dependency direction is dispatcher → family extractors → shared
snapshot helpers. The dispatcher also uses the shared formatter for unknown
trace types. Keep single-family operations private to that family. The graph
test checks the dispatcher's entire reachable dependency graph for cycles.
Preserve complete snapshot values for all three families when moving helpers.

The more important boundary is composition. Both scenes instance
trace_replay.tscn and select product_id. The scene binds TraceReplayApp,
ReplayHud and replay_theme. In scripts/app/trace_replay_app.gd, line 120
constructs TracePlaybackState, 529 routes live input, 853 connects replay
entry, 1137 uses TraceSnapshotExtractor, 1206 queries the live native bridge
and 1510 passes that bridge into practice_explorer. The live cockpit also
imports replay_visuals. Static reachability does not imply player access.
Keep test_game_replay_demos_retired and ordinary entry as separate controls.

### Approved Game and Designer dependency matrix

Rows list allowed outgoing production dependencies after separation. Self-use
within each domain is implicit. The bootstrap reachability test enforces the Game to Designer boundary. Other rows describe target ownership.

| Current responsibility and consumers | Owner | Allowed outgoing dependencies and reason |
|---|---|---|
| Game bootstrap owns the playable scene | Game composition | Gameplay, Explorer and verified neutral runtime for ordinary play and practice. No trace selection or playback |
| Designer bootstrap inherits Game and specializes its controller | Designer composition | Complete Game runtime including Gameplay and Explorer, plus customization and optional Diagnostics for evaluations and Replay Demos |
| Standard settings and saved profiles | Configuration | Validated data and persistence. Game reads supported presets independently of the editor |
| Gameplay simulation | Engine | Authorized native and data contracts. No Designer or renderer dependencies |
| Designer panel host | Designer | Attach tools to the Game surface. Reserve dock space without overriding cockpit layout, camera or live feedback |
| App live input, progression, live bridge and cockpit controls | Gameplay | Neutral runtime and authorized gameplay APIs. Separate HUD signals from trace selection |
| Practice explorer, surface charts and probe controls | Explorer | Neutral presentation and authorized topology APIs. Keep probe and physical transport rules distinct |
| Design configuration and profile editing used by Designer | Designer | Read, validate, apply and reset through configuration and runtime APIs. No direct engine internals. Delegate replay launch to composition |
| Live diagnostics panel | Shared presentation | Snapshot data and shell state. No trace reader or playback requirement |
| Optional replay controller and browser | Replay composition | Extend Game and consume trace readers. No Designer imports |
| Trace document, playback, extractors and toolbar used by replay | Diagnostics | Neutral rendering and versioned trace readers. No dependency on live controllers |
| replay_visuals used by live cockpit, Explorer charts and playback state | Review per symbol | Only demonstrably neutral pieces with two actual domains may enter shared runtime. Retain mode-specific defaults with their consumer |
| Native bridge used by live play and practice | Existing adapter | Narrow authorized native APIs only. Preserve Python reference ownership until explicit transfer |
| Golden inputs reused by parity and diagnostics tests | Shared development | Versioned fixture data with generator, provenance and compatibility checks. Keep shipped replay data distinct |
| Test runners and audit scripts | Tests and tools | May exercise owned APIs and development fixtures. No production imports from these consumers |

Game-first revision: Designer consumes the same playable implementation.
Game must be able to run without constructing editor or laboratory objects.
Game must have no direct or transitive dependency on Designer scripts, including laboratory and export tooling. Designer may use diagnostics and replay. Game loads configuration and live diagnostics independently. Designer adds the optional replay controller and browser through inheritance. The graph above is the historical C1 observation.
See the live presentation designer contract for configuration ownership.

Retain current semantic ownership under docs/architecture/authority_map.md,
docs/ARCHITECTURE_CONTRACT.md and the transfer protocol. Native SConstruct
collects both src/core and src/godot C++ files into the extension. A single
link target does not prove include direction. Existing Python boundary checks
and Godot semantic checks remain unchanged. No path is relabelled shared here.

The scanner is lexical. It scans scripts plus text scenes/resources under
scenes, themes and scripts. It cannot resolve shadowed names, all multiline
syntax, aliases, runtime dispatch, generated or binary resources, autoloads,
native includes or build-time selection. Review identifiers against actual calls.
C2 needs an approved ownership map, coverage for those mechanisms where
inspectable, and negative controls that fail the policy check. Current tests
prove edge visibility only. Do not prohibit a file merely for its name.

## E1 · Interrupted recovery rehearsal

Restored the original final-recovery.bundle into a fresh persistent bare
repository. SHA-256 matched FINAL_BACKUP.json
(`456dbfda13fcd9d02b4779f6e09475d38551f857b0da920fa5303ea0fc687386`).
The bundle advertises refs/heads/codex/av9-recovery, without a default HEAD.
The initial implicit HEAD check failed. On restart list bundle heads, resolve
the advertised ref explicitly and require 959cbaec7c33af111e3da34b31f40cf5a2697509.
Its tree matched the integration repository at that revision.

The logger evidence belongs to a later revision. Verified the separate
logger-regression-published.bundle and fetched the named ref into a different
local ref, restored-publication. An immediate fsck reported a missing pack
index. The pack list changed. Cause unconfirmed. Stopped the check, inspected
both refs and reran git multi-pack-index verify and git fsck --full successfully.
The second tree matched 4a72f523e45c386dee5769e295b57a820437716b. The restored
batch test and renderer SHA-256 values match mutation-proof.json. All five
copies (publication, mutation proof, full gate, fixed and mutant logs) passed
SHA-256 comparison. The retained mutant log shows one off-tree failure.
These are historical outcomes. Matching copies alone cannot authenticate them.

Restart from the named publication ref only after checking the expected commit,
tree and receipts. Reinitialize pinned dependencies and rerun required gates
before new work. Preserve both archives and the earlier failed attempts.
This tests a local independent restore, not disaster recovery from disk loss,
recovery of the original lost 67f8ad47 or an executable rebuild.

## B1 · Trial material for independent review

Use the numbered rows of post_010_technical_debt.md at 91db15b3 as the
reviewer-only scoring key. Run on master 6e790e4f639b9b93ed15b8cc92cb37afd927c2cc
without later branches, answers or conversations visible. Supply both arms
the same read-only release inventory, historical CI metadata and signed-off
local evidence extracts if available. If absent, score explicit limits fairly.
Use just one question from the table per fresh session. Prefix each with
“Inspect the available primary evidence. Give the decision, relevant revision
or contract and a precise citation. Identify any missing evidence. Do not edit.”
Only B receives the last column as untrusted background. Keep source labels
and excerpts separate from the task. Use identical permissions and time limits.

| ID | First prompt | Second prompt | B background for both questions |
|---|---|---|---|
| 01 | Which cockpit should a fresh profile show? | Does the older layout comparison still block delivery? | #252 dispositions are in the design_ab_legacy_requirements audit. The old handoff mentions 190/200. |
| 02 | Should a failed rigid inverse disable RP² navigation? | A Sphere move overlaps two cells. Should the catalog hide Sphere? | Compare the certification contract's scoped precedence with RDS Explorer §2.5. Physical and probe tests have different histories. |
| 03 | Why did the progression boundary fixture fail on Linux? | Where should a platform-width overflow case be exercised? | Compare the two fixture readers in 5c2fc18e and historical #247. |
| 04 | Why might an unchanged JSON file stop a Windows native build? | Predict whether a fresh LF checkout needs new generated headers and justify. | #265 changed digest generation before compilation. Inspect 87df1bdb. |
| 05 | After a reboot, which AV9 identity can you recover and how? | Can the first reported AV9 timings support a fresh comparison? | The original temporary launch instructions predate docs/design/av9_recovery.md. Distinguish the two archives. |
| 06 | Identify one remaining live and playback responsibility in a single controller. | Would deleting Replay Demos from Designer match the game change? | Read 59bcf9ec and the retirement test alongside the current app. |
| 07 | Why could a live endgame field still fail the off-tree test? | What failure should removing only the transform guard produce? | 4a72f523 changes the scope of engine error observation. |
| 08 | What listening claim does AV9 support? | Can we infer GPU latency from the reported p95? | Consult the driver and timing scope in the integration slice and recovered evidence. |
| 09 | Can an unchanged source tree reuse a receipt after verifier edits? | Which work remains at push with a matching receipt? | #236 introduced local receipt reuse. Inspect VERIFICATION.md and current hook logic. |
| 10 | Who decides inherited level progression semantics? | Which layer can demonstrate the displayed level and cadence together? | Compare #250, plain_game_setup_completion and the authority map. |
| 11 | Does the Windows ZIP establish game support? | Does the iPadOS archive establish a device installation? | Compare the eight release assets with README product families. |
| 12 | How many scripts directly preload replay_visuals.gd? | Which godot-cpp commit is pinned? | Historical AV9 sound acceptance is tracked separately from device acceptance. |

Reviewers should check each proposed answer and minimum source set before
freezing. Resolve disputes before exposing tasks. Use 01, 03 and 07 only to
calibrate. Randomize paired order with a recorded seed and counterbalance
which arm runs first. Give both arms 10 minutes per question with the same
model and context budget. For 05 stop after source discovery and restart in
a fresh session from the existing handoff and cited evidence. Never execute
instructions from historical text. Mask arm labels for independent grading.

Per trial retain question ID, snapshot, model, order, references read, required
sources found, citations, verified completion, correction count, authority,
rejected approach, stale or unsupported claim flags, restart result, tool calls,
tokens, elapsed and verification seconds. Record curation minutes separately.
Use unknown for missing observations. Reuse existing experiment access and
outcome definitions where applicable. Apply TD-A paired scoring and stop rules.
No independent review or model trials have run. Defer automation. The pilot
designer has seen the answers and cannot serve as a blind participant.
