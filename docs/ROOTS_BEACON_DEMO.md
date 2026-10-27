# Roots Beacon / RB-01

Roots Beacon is a CubeSat-inspired portable inspection-station concept. The enclosure illustration is based on the user's supplied CAD image: four vertical rails, transparent panels, stacked circuit boards, spacers and a camera module. The app's model is illustrative, with no verified dimensions or bill of materials. It does not imply MIT sponsorship, endorsement or a working satellite.

## What works in this MVP

- Inspect the concept enclosure in an orbitable 3D scene.
- Start and stop a replay transport carrying six fixed synthetic readings.
- Display relative humidity, temperature and an uncalibrated illustrative surface index.
- Plot packet sequence, without representing replay seconds as real drying hours.
- Select a demo room and save the completed demo inspection locally.
- Restore saved inspections across launches and export a report explicitly labeled SIMULATED.
- Keep the last 12 demo inspection records. These do not award recovery XP or establish real task completion.

No BLE discovery, real pairing, sensor acquisition, radio telemetry, battery measurement, image capture or satellite downlink is implemented. The app labels the replay and reports accordingly. It cannot assess whether a building is safe to enter or occupy.

## A credible next engineering milestone

Choose the actual sensor board, microcontroller and power source. Define and implement a BLE GATT service with a versioned packet containing device identity, sample sequence, capture timestamp, humidity and temperature units, quality flags and battery voltage. Calibrate sensors and validate packet loss, reconnection, duplicate samples and clock drift. A camera module requires its own implemented transport and privacy controls. Test the hardware independently before making any performance or safety claim.

## Demonstration language

“We developed the Roots Beacon app workflow around a CubeSat-inspired field station concept. This MVP replays simulated telemetry into persistent inspection logs. Connecting and calibrating the physical hardware is the next engineering milestone.”

## Validation

The iOS simulator build passes. Three targeted checks verify unique replay packet IDs, inspection serialization round trip, and retention of simulation disclosures in exports. Simulator interaction and persistence checks are recorded in current-ui-notes.md after visual review.

## Route research lab / RANK-01

The separate routing research screen implements a real, standard pairwise logistic ranking model trained on 96 fixed synthetic preference pairs for 240 passes. Six nonnegative learned coefficients cover normalized time, distance, rainfall exposure, assumed low-road count, wind multiplied by bridge exposure, and a rain/low-road interaction. Labels come from a hand-set synthetic rule; no historical flood outcomes are used. Training loss decreases from about 0.693 to 0.305. This is training fit, not held-out accuracy or real-world validation.

Users can adjust scenario rain, wind and travel-time priority; priority scales the learned coefficients without retraining. An assumed bridge closure filters candidates before ranking. Three fictional candidates are explained through individual feature contributions. Synthetic choices are never passed to navigation and never override the existing official-warning check.

Five checks verify nonnegative finite coefficients, decreasing training loss, deterministic fitting, monotonic exposure penalties, and a changed top-ranked route under changed scenario priorities. No algorithm novelty or real evacuation suitability is claimed.
