# Resilient Roots: three-minute team script

Show all four names on the opening frame. Replace the name placeholders. Member 4 should be the teammate who completed the BWSI CubeSat challenge. Timings are editing targets; rehearse the complete narration and keep the final video under three minutes.

## Member 1 | 0:00-0:45

**Show:** Jacksonville overview, official warning, then a selected forecast time. Identify every team member in the opening title.

**Say:**

“In September 2017, Hurricane Irma pushed the St. Johns River to record levels. Water covered downtown Jacksonville streets, and hundreds of people were rescued across the metropolitan area. For families forced from home, reaching safety was only the beginning.

We're [Name One], [Name Two], [Name Three], and [Name Four]. We built Resilient Roots to help families understand flood conditions and organize recovery.

To help families follow local conditions, the app brings weather and tide data directly from the National Oceanic and Atmospheric Administration onto a map built with Apple's MapKit. Our code checks forecast timestamps before showing readings for the user's chosen place and time.”

## Member 2 | 0:45-1:30

**Show:** Adjust an illustrated depth around homes and vehicles. Open Compare Routes with its example-route notice visible. Change a setting and show its explanation.

**Say:**

“Once users have checked local conditions, they can explore what different water depths could look like around a home or car. Apple's SceneKit graphics framework powers this view, and our code lets them raise the illustrated water to see which parts become submerged.

For families considering a journey, the route comparison shows why travel time is only part of the decision. Our machine-learning model, written in Swift, weighs travel time against weather exposure and road characteristics. Its explanations help users understand why a shorter option can move down the ranking as conditions change.

The comparison uses sample routes. JaxReady provides official local evacuation instructions when families need to decide what to do.”

## Member 3 | 1:30-2:15

**Show:** Roots Beacon room history, photo, follow-up added to the Recovery checklist, and room export. Briefly show SwiftUI and its data manager in Xcode.

**Say:**

“After the flood, Roots Beacon gives each room a continuing record of photographs and dated observations. Families can see what changed between visits and share that history when requesting help, reducing the need to explain everything again from memory.

Each follow-up can then become a Recovery checklist task. Apple’s SwiftUI framework presents the screens as shared data managers update the records behind them. Our storage code keeps notes and photos on the phone so they remain available offline and between visits.

That turns individual observations into a recovery plan the family can keep following.”

## Member 4 | 2:15-3:00

**Show:** Your CubeSat CAD and the station preview briefly. Keep its simulated-reading notice visible. Return to the saved room record. Show the proposed pilot target as a caption, then end on the family-facing app overview.

**Say:**

“My experience building a CubeSat through MIT Beaver Works Summer Institute's Build a CubeSat Challenge inspired the Beacon station design. Its simulated readings show how future sensors could support these recovery records. Connecting physical sensors is our next engineering step.

Our goal is to seek a local recovery organization for a proposed pilot serving two hundred households. Assuming three residents per household, that could reach six hundred people.

Resilient Roots follows a family from the first warning through rebuilding. Our goal is to make that journey easier to follow so they can focus on the people who need them.”

## Recording notes — not spoken

- Originality refers to this project's combination of learned ranking, weather/road interaction features and visible explanations. The underlying pairwise logistic method is standard. Do not call it a new transformer, first-in-the-world algorithm or validated evacuation model.
- Keep the example-route notice visible. Its candidates and training preferences are synthetic; they are not surveyed roads or live navigation results.
- The outlook receives public forecast/tide inputs but its custom combined score is unvalidated. Keep its existing explanation visible. It does not forecast water depth at a home's address.
- Water depths in the 3D scenes are chosen illustrations. Forecast rain/wind are time-based official inputs. Do not imply the tide gauge supplies street-level depth.
- Personal room records and sample sensor records remain separate. No physical Beacon connection exists. The participant's BWSI experience does not establish an MIT partnership with the app.
- Pilot caption: “Proposed goal: 200 households × assumed 3 residents = 600 potential residents. No partnership confirmed.” This is not an enrollment count, measured impact, completed outreach or committed pilot.
- Member 3's shared record was verified in the simulator with a clearly labeled rehearsal visit and stock simulator photo. Replace these with your own explicitly labeled demonstration material for recording.
- Allow time for the closing sentence to land. Record short screen clips ahead of time and narrate across transitions. Do not race to fit every feature into the video.
- Avoid source files containing credentials. Names, purpose, audience, tools/languages and functionality must appear in the video.

## Sources and factual basis

- Historical opening: National Hurricane Center Irma report, https://www.nhc.noaa.gov/data/tcr/AL112017_Irma.pdf ; NWS Jacksonville event summary and photos, https://www.weather.gov/jax/TropicalEventSummary
- NOAA/NWS public API and forecast integration: https://www.weather.gov/documentation/services-web-api
- Jacksonville guidance: https://www.weather.gov/jax/briefings and https://www.jaxready.com/
- BWSI program: https://www.ll.mit.edu/outreach/beaver-works-summer-institute
- CubeSat participation: user's direct confirmation of building the CubeSat through the Build a CubeSat Challenge.
- Current video rules: https://www.congressionalappchallenge.us/wp-content/uploads/2026/05/2026-CAC-Rules.pdf
- Architecture and workflow descriptions checked against the current Swift source and simulator behavior.
