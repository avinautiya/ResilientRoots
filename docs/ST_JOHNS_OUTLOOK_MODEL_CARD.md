# St. Johns Compound Flood Outlook, version 1

## What is implemented

A 24-hour, hourly, experimental **relative index**, calculated on the device from public weather and tide feeds. It is not a trained transformer, a calibrated probability, an inundation forecast, or a validated evacuation model. No accuracy, novelty, or competition-outcome claim has been established.

The chart can be scrubbed by hour and switched among San Marco, Jacksonville Beach, and Ponte Vedra Beach. An explicitly labeled synthetic scenario demonstrates the same calculation without pretending to be live data.

## Inputs and provenance

- NWS point discovery and forecast grid: https://www.weather.gov/documentation/services-web-api
- Quantitative precipitation: mm accumulated over the source interval. The app apportions each interval by time overlap to obtain rainfall in the following six hours.
- Wind: km/h and meteorological direction in degrees from the NWS grid.
- NOAA CO-OPS Mayport (Bar Pilots Dock), station **8720218**: hourly astronomical tide predictions and, when fresh, preliminary water-level observations.
- Tide and water level use the same **MHHW datum**, metric units, UTC timestamps: https://api.tidesandcurrents.noaa.gov/api/prod/
- Mayport is a regional reference. Its water level is not a neighborhood's water depth above the ground.
- Official NWS point alerts are displayed separately from the experimental index. Coastal warnings without polygons remain visible in the local summary.

## Calculation

For each future hour h:

- R = clamp(six-hour rainfall / 50 mm, 0, 1)
- Residual = latest observed water level minus interpolated astronomical tide at the observation time.
- Projected residual = Residual × exp(-h / 6). This is a hand-specified decay, not a learned or physically validated surge forecast.
- T = clamp((astronomical tide + projected residual + 0.3 m) / 0.9 m, 0, 1)
- W = clamp(wind speed / 40 km/h, 0, 1) × max(0, cos(direction - 45°))
- Index = clamp(100 × (0.50R + 0.35T + 0.15W + 0.20RT), 0, 100)

The thresholds at 35 and 65 are demonstration categories, not official warning thresholds. Weights, normalizers and decay have not been calibrated against flood outcomes. Absence of an alert or a lower index does not establish safety.

## Missing and stale data

Required rain, wind and tide coverage must span the complete horizon; missing values do not become zero risk. NWS forecasts older than 36 hours or dated more than 15 minutes into the future are rejected. Observations older than two hours are excluded; the UI identifies when no observed residual is available. Tide interpolation does not extrapolate beyond coverage or bridge gaps longer than two hours. A failed alert feed is shown as unavailable, rather than as no alerts.

## AR waterline

A separate ARKit feature detects horizontal surfaces and places a life-size water plane and depth staff. One scene metre equals one real-world metre. Users choose an illustrative depth; the app never turns a tide datum or the relative index into a claimed depth on their street. AR sessions stop when the app leaves the foreground. Camera access begins only after the user chooses Start AR.

The simulator has no camera AR. It displays a labeled interactive 3D depth study. Camera placement, tracking, scale accuracy and lifecycle need validation on a supported physical iPhone before claiming device-tested AR.

## Local scope

The interface and examples focus on the lower St. Johns River, Atlantic coastal influence and First Coast communities relevant to Florida District 5. Official local guidance remains at https://www.jaxready.com/ and https://www.sjcfl.us/evacuation-information/.

The Jacksonville routing destination is Atlantic Coast High School, used only as a reference facility. Its address was verified against Duval County Public Schools and its coordinates resolved through Apple Maps. No current shelter opening, capacity, accessibility or service availability is claimed. Official point flood warnings block prototype routing.

## Validation completed

- 15 production-math checks: interval parsing and accumulation, tide interpolation and gaps, monotonic inputs, index bounds, synthetic labeling, complete recorded-feed horizon, stale forecasts and observations.
- 5 coastal-alert checks, including the actual recorded San Marco coastal warning with null geometry and MultiPolygon decoding.
- iOS Simulator build passes. Live-screen and AR-fallback visual checks are recorded separately in the task notes.

## Before describing this as a trained prediction model

Collect historical rainfall, tide, observed residual and flood-impact labels; choose a measurable target and lead time; split by time and storm to avoid leakage; compare persistence and simple statistical baselines; then train and evaluate a temporal model. Report held-out performance, uncertainty, calibration and failure cases. A transformer architecture alone does not establish novelty or useful skill.

## Accurate demonstration description

“Resilient Roots combines official rainfall, tide and wind forecasts into an explainable experimental outlook for Jacksonville, then lets people explore illustrative flood depths at life size with AR.”
