# Resilient Roots: rubric-to-evidence plan

## What the supplied rubric rewards

The provided PDF is labeled **2021 CAC Rubric Guide**, rather than a confirmed 2026 Florida District 5 scoring sheet. It gives five points each for ideology/relevance, impact, video structure, function, code explanation, and UI: 30 possible points. Treat it as the requested planning framework, not a guaranteed current district score or a promise of winning.

| Category | Strong evidence in this project | Change or demonstration | Remaining limit |
|---|---|---|---|
| Ideology / relevance | Jacksonville, lower St. Johns, Mayport tide reference, NWS forecast inputs, official local resources | First Coast field guide links conditions, spatial understanding and recovery records; opening shows a local household's questions | No measured user-research or community adoption claim |
| Impact | Helps people understand inputs, keep observations and work through tasks | New offline recovery journal stores drafts, timestamps saved observations and exports text; show one note alongside the checklist | No claim of prevented losses, saved lives, certified inspections or verified re-entry safety |
| Structure | Four distinct roles, one continuous journey | Four 45-second segments with screen cues and an emotional opening/close; all names, app purpose, audience and tools included | Rehearse actual delivery; a word-count estimate is not a measured runtime |
| Function | Live public feeds, missing/stale-input guards, 3D controls, persistent tasks, records and standard learned ranking | Show input -> changed output -> saved result. Demonstrate warning handling, not a fabricated safe evacuation | Physical AR not validated on a supported iPhone; hardware transport and route candidates are simulated |
| Code | Forecast interval alignment, training gradients, hard closure exclusion, Codable persistence | Show a readable source crop and explain what it does and why. Prefer two clear examples over listing frameworks | No claims of novel transformer architecture or validated prediction accuracy |
| UI | Forest/ivory system, local line drawings, custom medals, named tabs and source labels | New guide reduces feature hunting; journal opens from Recovery's pencil button or Help guide; saved notes are distinct from synthetic Beacon packets | Guide and journal were visually checked in the simulator; physical-device and user studies remain |

## Changes completed in this pass

1. Recovery journal: on-device draft storage; timestamped observations with a room/place label; local saved-note restoration; shareable text report. No external API is required for writing or reading notes. Notes are user-entered records, not sensor measurements or professional assessments.
2. First Coast field guide: a coherent three-step journey in Help, with direct links into the outlook, waterline lab and journal, plus NWS Jacksonville and JaxReady sources. It states which parts are research and which use external AI.
3. BWSI provenance: the engineering notes now identify a team member's CubeSat work through the MIT Beaver Works Summer Institute Build a CubeSat Challenge as the inspiration. They do not claim an institutional app partnership or endorsement.
4. A four-speaker script and actual-code recording plan. The strongest originality claim is the integrated Jacksonville recovery experience and explainability, rather than a fabricated new algorithm.

## Code crops for the video

### Forecast handling, `Views/JacksonvilleOutlookView.swift`

Show `JaxField.accumulated` and the required-interval guard in `JaxOutlookMath.make`. Explain: QPF values cover intervals; prorate their overlap with the next six hours and reject missing coverage. Missing data must not become a misleading low value. Tide values use MHHW, while illustrative water depth is measured from a chosen ground/floor reference.

### Routing ML, `Views/EngineeringLabs.swift`

Show `RouteLabCandidate.features` and the gradient update in `RouteLabModel.train`. Explain: compare feature differences between paired examples; logistic prediction produces an error against a synthetic preference label; gradient descent updates coefficients, with regularization and a nonnegative constraint. The rain/low-road interaction captures combined assumed exposure. A closure is a hard candidate filter before scoring. This is a standard synthetic learning-to-rank experiment, not tested evacuation intelligence.

### Persistence, `Views/EngineeringLabs.swift`

Show `RecoveryFieldNote`, its `report`, and the journal's save action. Explain: Codable serializes the user's timestamped record into local AppStorage. The report preserves the observation and its limitation. Synthetic Beacon inspections use a separate storage key and explicit simulation label.

Never record the app entry source or service configuration containing credentials. This is a recording constraint, not evidence that credentials are secure in the current project.

## Recording route

- Overview -> San Marco outlook -> scrub time -> method disclosure.
- 3D vehicle or waterline preview -> change depth. Use real AR footage only after a physical-device check.
- Routes -> Routing research lab -> change parameters -> show ranking changes -> exclude bridge -> show contributions.
- Recovery -> Roots Beacon -> connect demo -> saved simulated inspection.
- Recovery -> pencil icon -> save a user observation -> checklist -> medal.
- Help -> First Coast guide if needed for a coherent transition. Do not spend video time touring every settings screen.

## Validation and honest claims

The current simulator build passes. Two new checks pass for journal serialization and report contents. The guide was opened from Help and its journal link worked. A clearly labeled rehearsal observation was entered and saved through the UI. Previous engineering checks covered three Beacon record properties and five routing-model properties; these are not field validation. Existing outlook/coastal-alert checks and earlier visual checks are documented separately. No hidden evaluation dataset, measured accuracy, formal MIT collaboration, physical pairing, live route exposure survey or guaranteed contest result is established.

## Sources

- Supplied `CAC-Judging-Rubric.pdf` (2021 guide), inspected in full including its table.
- 2026 video requirements: https://www.congressionalappchallenge.us/wp-content/uploads/2026/05/2026-CAC-Rules.pdf
- Jacksonville context and current briefing: https://www.weather.gov/jax/briefings
- Local authority: https://www.jaxready.com/
- Program context: https://www.ll.mit.edu/outreach/beaver-works-summer-institute
- BWSI participation: user's direct confirmation that their CubeSat was built through the Build a CubeSat Challenge.
