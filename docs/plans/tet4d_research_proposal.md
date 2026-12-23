# Tet4D research proposal: Can players learn to reason in four spatial dimensions?

Role: supporting research proposal

Status: proposed for review, 2026-12-23

Parent: [Spatial Intuition Research Plan](spatial_intuition_research_plan.md)

Supersedes: none

## How this proposal fits the programme

The [professional programme](professional_godot_game_programme.md) owns sequencing and readiness gates. The parent plan owns research priorities. This document explains the scientific argument and proposes a study within those boundaries. It grants no permission to recruit, collect, deploy or change schemas.

| Decision | Current basis | Still to approve |
| --- | --- | --- |
| E1–E2 | Bounded Explorer MVP exists. Use a fixed bounded study configuration regardless of public topology options. | Novice comprehension, interface review and frozen study build. |
| E3 | [Measurement contract](assessment_measurement_contract.md) owns point scoring, allocation, coverage and pilot defaults. H1 measures within-family transfer. | Operational forms including C length, calibration, final eligibility, analysis, sample size and H3 retention interpretation. |
| E3 extension | Section 5 proposes H2. It is optional for the first coordinate study. | Validate visual items independently and approve a separate instrument before using H2. Without it, omit H2, its time block and all claims of cross-format transfer. |
| E4 | [Storage contract](e4_assessment_storage_contract.md), [local PostgreSQL](e4_local_postgresql.md) and [journal and sync](e4_client_journal_and_sync.md) cover synthetic work. | Review, authorization, operational recovery and independent export reconstruction before human data. |
| E5 | Pilot before confirmatory recruitment. | All additional thresholds, staff, timings, costs and power scenarios below are proposals. No readiness gate is closed here. |

Two scheduled participant sessions contain **three E4 coordinate visits**. Close baseline before allocation, then record immediate posttest separately in session one. Session two holds retention. A separate visual block cannot occupy a coordinate slot or reuse a phase. A closed visit and a form meeting the analysis coverage rule are distinct facts.


A controlled study of transfer and retention with Tet4D

> A player learns to turn a piece through a fourth axis. Can that player predict what will happen to an unfamiliar object when the controls, the display and the task all change?

### Abstract

Tet4D presents a four-dimensional board as a sequence of three-dimensional sections. Moving along the fourth axis changes which section contains a cell. Rotating through that axis can redistribute an entire piece across sections. The distinction gives us a way to ask what a player learns through manipulation.

We propose a randomized comparison of guided 4D and 3D practice in the same software. Adults without formal 4D rotation training will predict the coordinates of a marked point before and after practice. A delayed test will measure retention. A separate visual task will test whether any advantage extends to unfamiliar multi-cell structures viewed in a different coordinate basis.

The primary outcome is the adjusted difference between groups in immediate accuracy on unseen coordinate problems. The strongest evidence would combine that advantage with successful visual transfer, fewer errors characteristic of treating sections as independent, and persistence after a week. Coordinate gains alone support a narrower conclusion. An explicit arithmetic strategy can produce perfect answers.

### What the project would contribute

An independently scored item bank, a reproducible intervention and an estimate of the additional learning produced by a short session of 4D practice. The instrument and a well-estimated null result would each be useful even if the larger claim about spatial intuition fails.

> Decision sought  /  Support instrument development, novice testing and a 24-person feasibility trial. Release funding for a full trial only after measurement, ethics and feasibility review.

Status  /  Research design for review. The repository plan and contracts govern existing project commitments [1–3]. Sample sizes, extensions and costs below are planning assumptions. No participant results are reported.

## 1. What would count as learning?

Previous studies make the question plausible. They also show why a single score is difficult to interpret.

### What earlier experiments established

Aflalo and Graziano found that people could learn to point back towards an unseen starting point after travelling through a virtual 4D maze [4]. That task requires updating a displacement. Predicting how an extended object changes orientation poses a different problem.

Participants in a virtual reality study made judgments about 4D lengths and angles [5]. Miwa and colleagues used interactive hypercubes to investigate spatial transformations and the use of coordinate frames [6]. The latter is a close precedent. A claim that Tet4D is the first interactive system for learning 4D transformations would be untenable.

Work on rigidity discrimination shows that people can use information about four dimensions while leaving the nature of their subjective experience unresolved [7]. This distinction matters here because a player can reason correctly with labelled slices without experiencing a unified four-dimensional image.

### Why a game requires an active comparison

The broader spatial-training literature reports improvements across tasks [8]. A controlled Tetris study found no transfer advantage even after adding explicit instruction [9]. Success in a game may reflect better planning, motor routines or recognition of frequent configurations. Any of these could raise scores without changing geometric reasoning.

### The question Tet4D can isolate

The same interaction system supports three and four dimensions. We can hold the teaching schedule, general visual style and response demands approximately constant while changing the transformations practised. Exact integer geometry supplies answer keys independent of a player's path through the software.

> The target is functional competence. Can a learner use relations involving a fourth coordinate to solve a problem that was never demonstrated? A behavioural experiment cannot establish what four-dimensional space feels like.

This is a focused review of relevant precedents. Before submission, update the search in PsycINFO, Scopus and IEEE Xplore using combinations of “four-dimensional”, “hyperspatial”, “mental rotation”, “training”, “slicing” and “transfer”. Record exclusions and check citations of [4–7] before asserting priority.

## 2. Competing accounts of improvement

A fourth coordinate can function as a label, a number in an algorithm or a spatial relation. The experiment separates some predictions of these accounts. Several strategies may coexist within one participant.

|Account|Predicted pattern|Most informative challenge|
| --- | --- | --- |
|Control learning|Faster play and fewer wrong commands. Little change outside the game.|Remove gameplay controls during testing.|
|Independent slices|Good performance within a slice. Errors when a single slice must split across several.|Include a plausible answer preserving original slice membership.|
|Coordinate rule|High accuracy on point problems. Cost increases when several cells must be tracked.|Change the display and remove numeric readouts.|
|Flexible spatial reasoning|Accuracy survives new objects and changed slicing axes. Fewer errors on cross-slice relations.|Test an untrained relation and delayed performance.|

### Confirmatory question

H1. Does assignment to guided 4D practice increase mean immediate held-out coordinate accuracy compared with guided 3D practice? Estimate the difference in percentage points with a two-sided test. A disadvantage is scientifically meaningful.

### Key secondary questions

H2. Does the 4D arm identify more correct transformed objects under a changed slicing axis? This proposed extension requires independent calibration. Use a fixed testing sequence, H1 then H2. Report both estimates even if H1 fails.

H3. Is there still a group advantage on unseen coordinate items at day seven? Estimate the delayed contrast and its uncertainty. A smaller point estimate at follow-up alone does not establish decay.

### Exploratory mechanisms

Compare effects on XW, YW and ZW with effects on XY, XZ and YZ. Also examine opposite turns, unchanged answers and response times. A relative W advantage can arise when the 3D group improves on ordinary planes. Publish both component contrasts.

> An efficient symbolic solver could also pass the visual task. Cross-task transfer strengthens a claim about flexible performance. It cannot uniquely identify a mental representation.

## 3. One platform, two practice conditions

Use a frozen desktop Godot build on matched workstations. The [repository README](https://github.com/mousomer/tet4d/blob/50e877b7cf35da9a094139dbe15b8981bb206cb3/README.md) describes 3D and 4D play, Explorer, camera controls and fourth-axis rotations [1]. Verify the study configuration separately. The public release alone does not establish novice usability.

### Shared conditions

Run bounded, single-object Explorer with gravity, score, hold, ghost hints, automatic camera changes and topology crossings disabled. Keep the camera and basis fixed during prescribed trials. Centre objects with clearance for all required turns. Avoid collisions, kicks and clipping. Give both groups the same neutral introduction to reading the assessment axes.

|Time|Guided 4D practice|Active 3D comparison|
| --- | --- | --- |
|0–3 min|Locate a marked cell across W slices. Distinguish translation and turn.|Locate a marked cell across depth. Distinguish translation and turn.|
|3–9 min|Six guided turns, one per plane, with visible before and after states.|Six guided turns, two per plane, with identical feedback timing.|
|9–15 min|Six new target poses. Predict, execute and compare. Balance signs across the twelve trials.|Six matched target poses. Predict, execute and compare. Balance signs across the twelve trials.|

### Delivery and fidelity

Each one-minute trial begins with a highlighted pivot and an indicated turn. Ask the learner to point to a destination region, execute the indicated operation and compare with a standard overlay. Give one demonstration at the same time even after an error. No scored coordinate entry, solution formulas or assessment objects appear in practice.

Match cell count, asymmetry and required actions where possible. Record completed trials, active minutes and assistance. Ask about expected benefit before training and perceived difficulty afterwards using identical five-point scales. Keep these post-allocation measures out of the primary adjustment set.

> The comparison estimates the effect of replacing 3D practice with 4D practice. Extra keys, visual complexity and fewer repetitions per plane remain part of that comparison. Isolating the display itself requires another experiment.

## 4. A precise test with a narrow interpretation

The repository’s E3 contract [2] defines the coordinate task. A marked point, pivot, ordered plane and signed quarter-turn appear in a fixed frame. Participants enter four integers in X, Y, Z, W order. The assessment uses no gameplay commands.

### Worked example for the research team

Take pivot p = (3, 3, 3, 3) and marked point q = (5, 4, 3, 2). The offset q − p is (2, 1, 0, −1). For a positive XW turn, Tet4D maps the selected pair (a, b) to (b, −a). The new offset is (−1, 1, 0, −2).

|Submitted coordinates|Classification|Score|
| --- | --- | --- |
|(2, 4, 3, 1)|Correct after adding p|1|
|(4, 4, 3, 5)|Opposite turn|0|
|(5, 4, 3, 2)|Unchanged|0|
|(2, 4, 3, 5)|Other coordinate error|0|
|Incomplete or malformed|Invalid if submitted|Missing|

### Prevent accidental practice

Construct twelve-slot A and B forms. For planning, assume twelve slots for delayed C pending calibration, one turn in each direction for all six planes. Balance zero components, offset sizes, pivot locations, visual clutter and negative values where permitted. Reject invariant points, out-of-bounds inputs and out-of-bounds answers. Freeze the glyph convention used by Explorer.

Normalize plane order and reverse the sign when swapping axes. Compare the normalized turn and point-minus-pivot vector across banks, including demonstrations. This catches translated duplicates. Separately audit reflected and axis-permuted variants. Preserve versioned stimulus and presentation fingerprints for reconstruction.

### What the score means

Correctness requires all four coordinates. Interrupted and unpresented slots retain distinct missing statuses. Keep invalid drafts editable. Permit one terminal outcome per slot with no feedback or retry. A form with 9 correct answers from 10 valid entries scores 90%. Its assigned-slot bounds are 75% to 91.7%.

> Every turn changes at most two coordinates. A participant can ignore the other dimensions while calculating the answer. This is the reason for the second instrument.

## 5. Can learners reconstruct a changed object?

Show a novel connected object in W slices. Indicate a turn through W. Present four possible outcomes in sections indexed by Z, with X, Y and W visible within each section. The source remains visible. Participants select a diagram without manipulating it. Give both arms the same unscored static example of how to read a Z section.

### A diagnostic item

For the answer key only, use offsets relative to the pivot. Start with a bent chain of four cells. A positive XW turn sends (x, y, z, w) to (w, y, z, −x). The table shows what the renderer must draw.

|Cell|Initial offset|After turn|Output section|
| --- | --- | --- | --- |
|A|(0, 0, 0, 0)|(0, 0, 0, 0)|Z = 0|
|B|(1, 0, 0, 0)|(0, 0, 0, −1)|Z = 0|
|C|(1, 1, 0, 0)|(0, 1, 0, −1)|Z = 0|
|D|(1, 1, 1, 0)|(0, 1, 1, −1)|Z = 1|

The A–B link now runs along W. C and D remain neighbours despite appearing in different panels. This example illustrates the rule. Use more complex items for testing, including objects already spanning W. Five or more cells are necessary for an object with affine rank four.

### Construct the alternatives

Generate the correct answer, inverse turn, unchanged object and a wrong-plane rotation preserving W. Reject duplicates under the displayed view. Balance answer position and check that colour, bounding boxes, cell count or one conspicuous endpoint cannot consistently reveal the key. Include trials where alternatives agree on a marked cell and differ elsewhere.

### Scoring and validation

Pilot twelve four-choice items after the immediate coordinate form, two signs × three W planes × two objects. Use accuracy among at least nine valid answers. Random guessing gives 25% with uniform choice. Compare groups directly. Test a separate matched set with familiar W sections during calibration to diagnose whether re-slicing alone overwhelms performance.

> If independent calibration or storage approval fails, withhold H2 before registration. Keep the coordinate trial and restrict its conclusions. A confusing instrument cannot adjudicate competing accounts.

## 6. From novice observation to a trial

Recruit adults through community and university channels using neutral wording about learning spatial puzzles. Include people able to use the designated build with available accommodations and without formal 4D rotation training. Exclude prior study participants and people with assessment-bank access. Record prior Tet4D, mathematics, 3D modelling and gaming experience in coarse bands.

### Development cohorts

|Phase|Proposed size|Decision|
| --- | --- | --- |
|Novice observation|8 adults in two rounds|Can novices find a turn, recover orientation and distinguish object, camera, slice and basis changes?|
|Item calibration|36 adults|Balance all six orders of A/B/C. Check difficulty, order, timing and visual items without answer feedback.|
|Randomized feasibility|24 adults|Aim for six per arm and sequence combination. Test the complete procedure and delayed return.|
|Main trial|Set after calibration|Recruit a fresh sample. Exclude development data from efficacy estimates.|

### Allocation and masking

Assign A→B or B→A in equal proportions before baseline. After baseline, an independent service or custodian releases the next concealed 1:1 assignment within sequence using randomly varied blocks of four and six. Preserve allocation history separately. Participants see the dimension they practise. Use scripted instructions, automatic scoring and masked arm labels until analysis checks are signed off.

### Participant schedule

Session 1 reserves 60 minutes. Allow 8 minutes for consent and orientation, 10 for baseline, 15 for practice, 10 for immediate testing, 12 for visual transfer and 5 for ratings and breaks. Time from presentation to submission is measured separately from loading. When the form window ends, preserve incomplete slot status.

Session 2 reserves 15 minutes on day 7, accepting days 5–9. Administer C before any refresher. Record intervening practice and flag late visits for sensitivity analysis. Invite every randomized participant back regardless of adherence. Defer solution explanations until follow-up closes.

> The posttest itself may teach a strategy. Both groups receive the same test schedule. Retention therefore concerns the complete learning and testing sequence.

## 7. When the experiment may proceed

A numerical threshold triggers review. It does not certify validity. Freeze decisions and rationale before opening the main trial. Use fresh participants to retest material revisions.

### Instrument review

Have two independent reviewers generate answer keys from the signed-plane definition and compare with the engine. Test inverse recovery, four successive quarter-turns, unchanged off-plane coordinates, distance preservation and non-origin pivots. Check that camera movement never changes the object state. Run both 3D and 4D camera-relative input regression tests.

Observe novice errors directly. Ask participants to identify face neighbours whose Manhattan distance in four coordinates is one, including visually adjacent cells that are far apart. Repeated confusion across the final observation round requires interface revision and another review.

For calibration, model accuracy by form and presentation order with participant effects. Report uncertainty, item omissions, median time, endpoint clustering and split-half reliability across balanced halves. Examine form C separately. A gap below ten points in a small cohort is weak evidence of equivalence.

|Provisional trigger|Action before recruitment|
| --- | --- |
|Adjusted form gap ≥10 points or ≥25% at either score extreme|Inspect plane, item and order effects. Replace ambiguous items and recalibrate.|
|Fewer than 20 of 24 complete immediate testing (under 80%)|Review burden and dropout by arm. Repeat feasibility if the schedule changes materially.|
|Under 90% valid slots among posttest completers|Audit input validation, timing and interruptions separately.|
|Fewer than 18 of 24 return in window|Review reminders and accessibility. Recalculate follow-up precision.|
|Any allocation breach, score mismatch or unrecoverable record inconsistency|Pause. Reconcile all affected records and rerun the failure scenario.|

### Independent sign-off

The study lead and a methodologist review anonymized summaries and intervals. The engineering lead demonstrates reconstruction from a clean export. The ethics lead confirms that amendments fall within approval. Log proceed, revise or stop decisions. The pilot estimates feasibility. Its observed treatment effect is too unstable to determine the target effect.

## 8. What a credible trial would cost in participants

The unit of randomization and primary inference is the person. Twelve responses from one learner cannot be counted as twelve independent learners.

### Primary estimand and model

Estimate the mean difference in immediate coordinate accuracy, in percentage points, under assignment to 4D versus 3D practice, regardless of adherence. For forms with at least nine valid slots use 100 × correct / valid. Treat lower coverage as missing. Regress immediate accuracy on arm, baseline accuracy and sequence. Report the arm coefficient, HC3 robust 95% interval, two-sided p value and group means.

### Planning assumptions

Use 8 percentage points as a provisional smallest worthwhile difference, approximately one extra correct response on a complete form. Confirm that value with educators and investigators before examining arm effects. Assume 80% power, two-sided α = .05, baseline–post correlation .50 and 15% unavailable immediate outcomes.

> Approximate randomized participants per arm = round up [2 × (1.96 + 0.842)² × SD² × (1 − 0.50²) / (difference² × 0.85)]. SD is the unadjusted posttest standard deviation in percentage points.

|Assumed SD|5-point effect|8-point effect|10-point effect|
| --- | --- | --- | --- |
|16 points|142|56|36|
|20 points|222|87|56|
|24 points|320|125|80|

Under the central assumptions, recruit 174 people, or round to 176 for balanced planning. With zero baseline correlation the same approximation requires 116 per arm. The 24-person feasibility study cannot resolve this question. The table estimates power for H1 alone.

### Before final registration

Use blinded pooled variability, observed coverage and calibration estimates to simulate bounded twelve-item outcomes, varying participant ability, item difficulty, baseline correlation and differential dropout. Run 10,000 replicates per candidate size through the intended analysis. Verify null rejection, interval coverage and power. If both endpoints are required for the central claim, size for the probability of passing both tests in sequence. Increase recruitment or narrow the claim before enrollment.

## 9. How different results change the claim

### Incomplete observations

Tabulate assigned, presented, valid, invalid, interrupted and unseen slots by arm and visit. Distinguish an absent participant from an export failure. Retain all randomized participants in their assigned groups. Recover verifiable records before imputation and document every correction.

Under a missing-at-random assumption, use 50 chained-equation imputations with predictive mean matching for missing participant scores, including baseline, arm, sequence, prior practice, available follow-up scores and coverage indicators. Include incomplete baseline scores in the procedure. Pool estimates and variances with Rubin’s rules. Inspect overlap and convergence. Report observed-case estimates alongside the main result.

For assigned-slot bounds, fill unresolved slots as failures in one arm and successes in the other, then reverse. Also lower imputed 4D scores by 5, 10 and 20 points, truncating at zero. Repeat for 3D. Report when the substantive conclusion changes.

### Secondary and exploratory work

Test H2 at .05 only after H1 passes at .05 in the predicted direction. Use the same covariates and coverage rule. Estimate H3 on in-window C and repeat including flagged visits. Fit an exploratory item-level logistic model with participant and item intercepts, arm, plane class, sequence and arm × plane class. Report marginal differences. If unstable, show descriptive plane-specific estimates.

Summarize error categories per valid response and median latency for correct trials alongside accuracy. Avoid interpreting faster responses alone as learning. Ask for strategies after retention, code independently with two masked raters and publish disagreements. Treat verbal accounts as supporting evidence.

|Observed evidence|Defensible interpretation|
| --- | --- |
|H1 and H2 positive, delayed advantage|Durable point learning with immediate cross-format transfer. Visual retention remains untested.|
|H1 positive, H2 uncertain|Within-family transfer established. Broader performance unresolved.|
|H1 uncertain, H2 promising|Exploratory visual signal requiring an independent test.|
|Upper H1 interval below +8 points|The prespecified worthwhile added benefit is unlikely under this dose.|
|Interval spans zero and +8|The trial cannot resolve a useful advantage.|

## 10. A dataset another team can reconstruct

The existing E4 contract describes synthetic assessment records [3]. Establish human-study readiness separately. Preserve the distinction between practice telemetry, assessment records, account data and software-development diagnostics.

### Proposed study dataset and E4 boundaries

The table describes analytical needs across systems. E4 v1 stores only typed coordinate attempts and coarse exposure. Keep eligibility, consent, contact keys, ratings, assistance, strategy reports and out-of-window adjudication in separately reviewed study processes. No free text or identity fields enter the v1 ledger. Use an approved join and minimize exports. Where a measure lacks approval, omit it and revise the analysis before registration.

H2 needs a versioned choice response, an independent phase or instrument namespace, immutable option order and answer key, displayed basis, object and view transforms, renderer version and error labels. Test duplicate submission, interruptions, withdrawal and independent scoring against synthetic fixtures. Review backwards compatibility with v1 exports, PostgreSQL and offline recovery before enabling this instrument. Never encode a choice as a coordinate tuple.

|Record|Facts required for analysis|
| --- | --- |
|Enrollment|Random study ID, protocol and consent version, eligibility, assigned sequence and group. Separate contact key.|
|Assignment|Visit, slot, form, item version, presentation, scoring version and frozen build. Create before attempts.|
|Response|Terminal status, valid coordinate tuple or choice, monotonic latency and interruption indicator.|
|Exposure|Practice condition delivered, active duration, trial count, assistance and coarse deviations.|
|Registry|Immutable items, display basis, answer keys, form order, normalization rules and provenance.|

### Engineering acceptance

Use an approved local queue with unique event identifiers, acknowledgements and retry-safe ingestion. Simulate loss of connectivity, duplicate delivery, restart during a trial, stale versions, withdrawal while offline and an absent visit. Reject conflicting terminal outcomes for adjudication. An independent analyst must reproduce all counts, classifications and estimates from the export and registry.

For 176 participants, three twelve-slot coordinate forms would assign 6,336 slots. Optional H2 adds 2,112 visual slots outside v1. Use E4's per-visit estimates for coordinate and audit capacity. Measure visual payloads, indexes, retries and backups independently. Exclude frame capture, raw key streams and continuous camera traces.

### Ethics and participant control

Secure institutional review and data protection review before any human activity, including novice observation. Identify the controller, lawful basis, processors, permitted locations and withdrawal limits. Obtain research consent separately from account registration. Provide accessible instructions, breaks, withdrawal without loss of earned compensation and a contact for concerns.

The standalone proposal considered 90 days for contact links and five years for analysis records. Neither period is adopted. The [platform plan](participant_data_platform_implementation.md) requires an approved schedule by record class. Preserve E4 access audit rows while the enrollment link is unrevoked and follow the approved post-revocation period and audited deletion rules. Document deletion from clients, queues and backups. Restrict access by role. Release synthetic records and analysis code by default. Review disclosure risk before releasing any participant data.

## 11. A staged programme with a stopping point

The schedule assumes access to a host institution, approved facilities and a working assessment build. Approval delays and recruitment rates can extend it. No external partner or funding is assumed to be committed.

|Period|Deliverable and responsibility|
| --- | --- |
|Months 1–2|Study lead and cognitive scientist review literature, finalize hypotheses and submit ethics materials. Engineer builds synthetic runner.|
|Months 3–4|After approval, UX researcher observes novices. Independent reviewers verify scorer, display and item banks.|
|Months 5–6|Calibrate forms, run feasibility cohort and publish the proceed or revise decision. Statistician simulates power.|
|Month 7|Freeze build, item registry and analysis. Register protocol and obtain approval for changes.|
|Months 8–11|Recruit about 11 randomized adults per week for 16 weeks. Complete follow-up and reconcile records.|
|Month 12|Lock data, run masked analysis, disclose allocation and report findings with reproducible materials.|

### Illustrative direct budget in euros

|Item|Calculation|Amount|
| --- | --- | --- |
|Novice and calibration cohorts|44 × €20|€880|
|Feasibility and main trial|200 × €25 including follow-up|€5,000|
|Session staffing|244 × 1.5 hours × €30|€10,980|
|Research engineering|240 hours × €55|€13,200|
|Methods and statistical review|80 hours × €65|€5,200|
|Facilities and data services|Planning allowance|€2,000|
|Total with 10% contingency|€37,260 + €3,726|€40,986|

Rates are assumptions, not quotations. The estimate excludes investigator salary, institutional overhead, new hardware, tax adjustments and repeat calibration. Each additional main-trial participant adds roughly €70 before contingency at these rates.

### Publication and follow-on work

Publish the instrument and calibration record first. Submit the randomized comparison regardless of direction, with deviations, recruitment flow and uncertainty. A later factorial study could cross 4D versus 3D with active manipulation versus matched playback. This would test the contribution of agency. Longer free play and non-Euclidean topology require separate hypotheses.

## 12. Sources and registration record

### Project authorities

[1] Tet4D. README and Spatial Intuition Research Plan. Product capabilities and E1–E5 programme. The November plan predates the current README description of Explorer. Novice acceptance remains a separate decision.

[Repository document](spatial_intuition_research_plan.md)

[2] Tet4D. E3 assessment measurement contract. Versioned coordinate scoring, proposed comparison, forms, timing and missingness defaults.

[Repository document](assessment_measurement_contract.md)

[3] Tet4D. E4 assessment storage contract v1. Synthetic record and reconstruction boundaries.

[Repository document](e4_assessment_storage_contract.md)

### Research literature

[4] Aflalo, T. N. & Graziano, M. S. A. (2008). Four-dimensional spatial reasoning in humans. Journal of Experimental Psychology: Human Perception and Performance, 34, 1066–1077. <https://doi.org/10.1037/0096-1523.34.5.1066>

[5] Human four-dimensional spatial intuition in virtual reality. Psychonomic Bulletin & Review (2009). <https://pubmed.ncbi.nlm.nih.gov/19815783/>

[6] Miwa et al. Learning 4-D Spatial Representations Through Perceptual Experience With Hypercubes. IEEE Transactions on Cognitive and Developmental Systems. <https://doi.org/10.1109/TCDS.2017.2710420>

[7] Perception of rigidity in three- and four-dimensional spaces (2023). <https://pubmed.ncbi.nlm.nih.gov/37663341/>

[8] Uttal et al. (2013). The malleability of spatial skills: A meta-analysis of training studies. Psychological Bulletin, 139, 352–402. <https://doi.org/10.1037/a0028446>

[9] Game over for Tetris as a platform for cognitive skill training (2018). Contemporary Educational Psychology, 54, 29–41. <https://doi.org/10.1016/j.cedpsych.2018.04.003>

### Registration record

Archive repository commit, executable digest, stimuli, scripts, allocation procedure, exclusions, visit windows, simulation results, stopping rules and analysis code before randomization in the main trial. Keep live answers and allocation schedules restricted. Publish time-stamped amendments and distinguish planned tests from exploratory analyses.
