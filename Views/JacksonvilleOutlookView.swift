import SwiftUI
import Charts
import Foundation

// MARK: - Transparent experimental outlook core
struct JaxPlace: Identifiable, Hashable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
    static let places = [
        JaxPlace(id: "san-marco", name: "San Marco", latitude: 30.3037, longitude: -81.6546),
        JaxPlace(id: "jax-beach", name: "Jacksonville Beach", latitude: 30.2947, longitude: -81.3931),
        JaxPlace(id: "ponte-vedra", name: "Ponte Vedra Beach", latitude: 30.2400, longitude: -81.3850)
    ]
}
struct JaxInterval: Decodable {
    let validTime: String
    let value: Double?
    var interval: DateInterval? { JaxOutlookMath.interval(validTime) }
}
struct JaxField: Decodable {
    let uom: String
    let values: [JaxInterval]
    func value(at date: Date) -> Double? {
        values.first { item in guard let i = item.interval else { return false }; return i.start <= date && date < i.end }?.value
    }
    // NOAA QPF is an accumulation over each interval, not an hourly rain rate.
    func accumulated(from start: Date, to end: Date) -> Double? {
        guard end > start else { return nil }
        var amount = 0.0, coverage = 0.0
        for item in values {
            guard let interval = item.interval, let value = item.value, value >= 0 else { continue }
            let overlap = max(0, min(end, interval.end).timeIntervalSince(max(start, interval.start)))
            if overlap > 0 { amount += value * overlap / interval.duration; coverage += overlap }
        }
        return coverage >= end.timeIntervalSince(start) - 1 ? amount : nil
    }
}
struct JaxGrid: Decodable {
    let updateTime: String
    let quantitativePrecipitation: JaxField
    let windSpeed: JaxField
    let windDirection: JaxField
}
struct JaxGaugePoint: Identifiable { var id: Date { date }; let date: Date; let metres: Double }
struct JaxHour: Identifiable {
    var id: Date { date }
    let date: Date
    let index: Double
    let rain6hMM: Double
    let astronomicalTideM: Double
    let residualM: Double
    let windKPH: Double
    let onshore: Double
    var level: String { index >= 65 ? "Higher combined reading" : index >= 35 ? "Elevated combined reading" : "Lower combined reading" }
}
struct JaxOfficialAlert: Identifiable { let id: String; let headline: String; let event: String }
struct JaxOutlook {
    let hours: [JaxHour]
    let issued: Date
    let loaded: Date
    let observation: JaxGaugePoint?
    let alerts: [JaxOfficialAlert]?
    let sample: Bool
    var peak: JaxHour { hours.max { $0.index < $1.index }! }
}
enum JaxOutlookError: LocalizedError {
    case invalid(String)
    var errorDescription: String? { if case .invalid(let text) = self { return text }; return nil }
}
enum JaxOutlookMath {
    static func date(_ text: String) -> Date? {
        let iso = ISO8601DateFormatter()
        if let value = iso.date(from: text) { return value }
        iso.formatOptions.insert(.withFractionalSeconds)
        return iso.date(from: text)
    }
    static func interval(_ text: String) -> DateInterval? {
        let parts = text.split(separator: "/").map(String.init)
        guard parts.count == 2, let start = date(parts[0]) else { return nil }
        let regex = try! NSRegularExpression(pattern: "^P(?:(\\d+(?:\\.\\d+)?)D)?(?:T(?:(\\d+(?:\\.\\d+)?)H)?(?:(\\d+(?:\\.\\d+)?)M)?(?:(\\d+(?:\\.\\d+)?)S)?)?$")
        let duration = parts[1] as NSString
        guard let match = regex.firstMatch(in: parts[1], range: NSRange(location: 0, length: duration.length)) else { return nil }
        let units: [Double] = [86400, 3600, 60, 1]
        let seconds = (1...4).reduce(0.0) { result, i in
            let r = match.range(at: i)
            return result + (r.location == NSNotFound ? 0 : (Double(duration.substring(with: r)) ?? 0) * units[i - 1])
        }
        return seconds > 0 ? DateInterval(start: start, duration: seconds) : nil
    }
    static func tide(at date: Date, points: [JaxGaugePoint]) -> Double? {
        guard let first = points.first, let last = points.last, first.date <= date, date <= last.date else { return nil }
        if date == last.date { return last.metres }
        for (a, b) in zip(points, points.dropFirst()) where a.date <= date && date < b.date {
            guard b.date.timeIntervalSince(a.date) <= 7200 else { return nil }
            let fraction = date.timeIntervalSince(a.date) / b.date.timeIntervalSince(a.date)
            return a.metres + (b.metres - a.metres) * fraction
        }
        return nil
    }
    static func index(rainMM: Double, tideM: Double, residualM: Double, windKPH: Double, direction: Double) -> (Double, Double) {
        // Hand-specified, uncalibrated feature fusion. This is NOT a flood probability.
        let rain = min(1, max(0, rainMM) / 50)
        let water = min(1, max(0, (tideM + residualM + 0.3) / 0.9))
        let onshore = max(0, cos((direction - 45) * .pi / 180))
        let wind = min(1, max(0, windKPH) / 40) * onshore
        return (min(100, max(0, 100 * (0.50 * rain + 0.35 * water + 0.15 * wind + 0.20 * rain * water))), onshore)
    }
    static func make(grid: JaxGrid, tides: [JaxGaugePoint], observed: JaxGaugePoint?, alerts: [JaxOfficialAlert]?, now: Date, sample: Bool = false) throws -> JaxOutlook {
        guard let issued = date(grid.updateTime), (-900...(36 * 3600)).contains(now.timeIntervalSince(issued)),
              grid.quantitativePrecipitation.uom == "wmoUnit:mm",
              grid.windSpeed.uom == "wmoUnit:km_h-1",
              grid.windDirection.uom == "wmoUnit:degree_(angle)" else {
            throw JaxOutlookError.invalid("Forecast is stale or uses unsupported units. No outlook was calculated.")
        }
        let observation = observed.flatMap { point -> JaxGaugePoint? in
            let age = now.timeIntervalSince(point.date)
            return (-900...7200).contains(age) && tide(at: point.date, points: tides) != nil ? point : nil
        }
        let residual = observation.map { $0.metres - tide(at: $0.date, points: tides)! } ?? 0
        var hours: [JaxHour] = []
        for h in 0..<24 {
            let time = now.addingTimeInterval(Double(h) * 3600)
            guard let rain = grid.quantitativePrecipitation.accumulated(from: time, to: time.addingTimeInterval(6 * 3600)),
                  let tide = tide(at: time, points: tides), let wind = grid.windSpeed.value(at: time),
                  let direction = grid.windDirection.value(at: time), wind >= 0, (0...360).contains(direction) else {
                throw JaxOutlookError.invalid("A required forecast interval is missing. Try refreshing; missing inputs are not treated as low risk.")
            }
            // Decay a measured residual rather than assuming today's anomaly lasts unchanged for a day.
            let projectedResidual = residual * exp(-Double(h) / 6)
            let (score, onshore) = index(rainMM: rain, tideM: tide, residualM: projectedResidual, windKPH: wind, direction: direction)
            hours.append(JaxHour(date: time, index: score, rain6hMM: rain, astronomicalTideM: tide, residualM: projectedResidual, windKPH: wind, onshore: onshore))
        }
        return JaxOutlook(hours: hours, issued: issued, loaded: now, observation: observation, alerts: alerts, sample: sample)
    }
    static func sample(now: Date = Date()) -> JaxOutlook {
        let iso = ISO8601DateFormatter()
        let rain = JaxField(uom: "wmoUnit:mm", values: (0..<32).map { h in
            JaxInterval(validTime: iso.string(from: now.addingTimeInterval(Double(h) * 3600)) + "/PT1H", value: h < 12 ? 3 + 2 * sin(Double(h) / 4) : 1)
        })
        let speed = JaxField(uom: "wmoUnit:km_h-1", values: [JaxInterval(validTime: iso.string(from: now) + "/PT32H", value: 32)])
        let direction = JaxField(uom: "wmoUnit:degree_(angle)", values: [JaxInterval(validTime: iso.string(from: now) + "/PT32H", value: 40)])
        let grid = JaxGrid(updateTime: iso.string(from: now), quantitativePrecipitation: rain, windSpeed: speed, windDirection: direction)
        let tides = (-2...32).map { h in JaxGaugePoint(date: now.addingTimeInterval(Double(h) * 3600), metres: -0.35 + 0.55 * sin(Double(h) * .pi / 6.2)) }
        // Align to whole seconds because the public feeds use timestamped intervals.
        let aligned = Date(timeIntervalSince1970: floor(now.timeIntervalSince1970))
        return try! make(grid: grid, tides: tides, observed: nil, alerts: [], now: aligned.addingTimeInterval(1), sample: true)
    }
}

// MARK: - Public feed integration
@MainActor
final class JaxOutlookStore: ObservableObject {
    @Published var outlook: JaxOutlook?
    @Published var loading = false
    @Published var error: String?
    private var requestID = UUID()
    func showSample() { requestID = UUID(); outlook = JaxOutlookMath.sample(); error = nil; loading = false }
    private func data(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: 25)
        request.setValue("ResilientRoots student app (https://github.com/avinautiya/ResilientRoots)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw JaxOutlookError.invalid("An official data feed is unavailable. Try refreshing again later. No forecast was calculated.") }
        return data
    }
    private struct TideResponse: Decodable {
        struct Item: Decodable { let t: String; let v: String }
        let predictions: [Item]?
        let data: [Item]?
    }
    private func gauge(_ data: Data, prediction: Bool) throws -> [JaxGaugePoint] {
        let result = try JSONDecoder().decode(TideResponse.self, from: data)
        let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd HH:mm"; formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.timeZone = TimeZone(secondsFromGMT: 0)
        let points = (prediction ? result.predictions : result.data)?.compactMap { item -> JaxGaugePoint? in
            guard let date = formatter.date(from: item.t), let value = Double(item.v), value.isFinite, abs(value) < 10 else { return nil }
            return JaxGaugePoint(date: date, metres: value)
        }.sorted { $0.date < $1.date } ?? []
        guard !points.isEmpty else { throw JaxOutlookError.invalid("The Mayport tide feed returned no usable data.") }
        return points
    }
    func load(place: JaxPlace) async {
        let id = UUID(); requestID = id; loading = true; error = nil; outlook = nil
        defer { if requestID == id { loading = false } }
        do {
            let base = "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?station=8720218&datum=MHHW&time_zone=gmt&units=metric&format=json&application=ResilientRoots"
            let formatter = DateFormatter(); formatter.dateFormat = "yyyyMMdd"; formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.timeZone = TimeZone(secondsFromGMT: 0)
            let begin = formatter.string(from: Date())
            let end = formatter.string(from: Date().addingTimeInterval(2 * 86400))
            async let tideData = data(URL(string: base + "&product=predictions&begin_date=\(begin)&end_date=\(end)&interval=h")!)
            async let observationData = try? data(URL(string: base + "&product=water_level&date=latest")!)
            async let alertData = try? data(URL(string: "https://api.weather.gov/alerts/active?point=\(place.latitude),\(place.longitude)")!)
            let point = try await data(URL(string: "https://api.weather.gov/points/\(place.latitude),\(place.longitude)")!)
            let json = try JSONSerialization.jsonObject(with: point) as? [String: Any]
            guard let properties = json?["properties"] as? [String: Any], let path = properties["forecastGridData"] as? String,
                  let gridURL = URL(string: path), gridURL.scheme == "https", gridURL.host == "api.weather.gov" else { throw JaxOutlookError.invalid("No official forecast grid was found for this place.") }
            struct GridResponse: Decodable { let properties: JaxGrid }
            let grid = try JSONDecoder().decode(GridResponse.self, from: await data(gridURL)).properties
            let tides = try gauge(await tideData, prediction: true)
            let observationBytes = await observationData
            let observation = observationBytes.flatMap { (try? gauge($0, prediction: false))?.last }
            let alerts: [JaxOfficialAlert]?
            if let raw = await alertData, let obj = try JSONSerialization.jsonObject(with: raw) as? [String: Any], let features = obj["features"] as? [[String: Any]] {
                alerts = features.compactMap { feature in
                    guard let p = feature["properties"] as? [String: Any], let event = p["event"] as? String, event.lowercased().contains("flood") else { return nil }
                    return JaxOfficialAlert(id: feature["id"] as? String ?? UUID().uuidString, headline: p["headline"] as? String ?? event, event: event)
                }
            } else { alerts = nil }
            let result = try JaxOutlookMath.make(grid: grid, tides: tides, observed: observation, alerts: alerts, now: Date())
            guard requestID == id, !Task.isCancelled else { return }
            outlook = result
        } catch {
            guard requestID == id, !Task.isCancelled else { return }
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Outlook interface
struct JacksonvilleOutlookView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var store = JaxOutlookStore()
    @State private var place = JaxPlace.places[0]
    @State private var hour = 0.0
    @State private var chartDate: Date?
    @State private var showingAR = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("FLORIDA 5 / FIRST COAST").font(AppType.label(10)).tracking(1.5).foregroundStyle(AppPalette.accent)
                            Text("The St. Johns\noutlook.").font(AppType.heading(29))
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        JacksonvilleRiverDrawing().frame(width: 105, height: 115)
                    }
                    Picker("Forecast location", selection: $place) { ForEach(JaxPlace.places) { Text($0.name).tag($0) } }
                        .pickerStyle(.menu).padding(10).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 12))
                    if store.loading {
                        VStack(alignment: .leading, spacing: 12) {
                            ProgressView("Reading rainfall, tide and wind forecasts…")
                            Text("NOAA Mayport + National Weather Service").font(AppType.body(12))
                        }.padding(20)
                    } else if let error = store.error {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Outlook unavailable", systemImage: "wifi.exclamationmark").font(AppType.label(17))
                            Text(error).font(AppType.body(14))
                            Button("Try live data again") { Task { await store.load(place: place) } }
                        }.padding(18).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                    if let result = store.outlook { resultView(result) }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Why Jacksonville is different").font(AppType.heading(20))
                        Text("The lower St. Johns meets the Atlantic. High tides and persistent northeast winds can slow drainage while rain adds more water. This outlook brings those conditions together so you can compare them over time.")
                            .font(AppType.body(14))
                        Link("NWS Jacksonville briefing", destination: URL(string: "https://www.weather.gov/jax/briefings")!)
                        Link("JaxReady: zones, shelters & local updates", destination: URL(string: "https://www.jaxready.com/")!)
                    }.padding(18).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 15))
                }.padding(20)
            }.background(AppPalette.paper).foregroundStyle(AppPalette.ink).tint(AppPalette.accent)
                .navigationTitle("Flood outlook").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { Task { hour = 0; chartDate = nil; await store.load(place: place) } } label: { Image(systemName: "arrow.clockwise") }
                            .accessibilityLabel("Refresh official outlook").disabled(store.loading)
                    }
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                }
                .refreshable { hour = 0; chartDate = nil; await store.load(place: place) }
                .task(id: place) { hour = 0; chartDate = nil; await store.load(place: place) }
                .sheet(isPresented: $showingAR) { FloodWaterlineARView() }
        }
    }
    private func resultView(_ result: JaxOutlook) -> some View {
        let selected = result.hours[min(Int(hour), result.hours.count - 1)]
        return VStack(alignment: .leading, spacing: 20) {
            Label(result.sample ? "ILLUSTRATIVE SCENARIO / NOT LIVE" : "WEATHER SERVICE + NOAA DATA", systemImage: result.sample ? "play.rectangle" : "antenna.radiowaves.left.and.right")
                .font(AppType.label(10)).tracking(0.7).fixedSize(horizontal: false, vertical: true)
            if !result.sample {
                Text("Updated \(result.loaded.formatted(date: .omitted, time: .shortened)) · \(place.name)")
                    .font(AppType.body(11)).foregroundStyle(AppPalette.ink.opacity(0.7))
                if let alerts = result.alerts {
                    if alerts.isEmpty { Text("No flood alert returned for this selected point. This does not mean flooding is impossible.").font(AppType.body(12)) }
                    ForEach(alerts) { alert in
                        VStack(alignment: .leading, spacing: 5) { Label(alert.event, systemImage: "exclamationmark.triangle.fill").font(AppType.label(15)); Text(alert.headline).font(AppType.body(12)) }
                            .padding(14).background(AppPalette.sand.opacity(0.24), in: RoundedRectangle(cornerRadius: 12))
                    }
                } else { Text("Official alerts could not be checked. See NWS Jacksonville for current warnings.").font(AppType.label(12)) }
            }
            VStack(alignment: .leading, spacing: 12) {
                if result.sample {
                    Label("Sample scenario · synthetic data", systemImage: "play.rectangle")
                        .font(AppType.label(11)).foregroundStyle(AppPalette.accent)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(selected.index, format: .number.precision(.fractionLength(0))).font(AppType.heading(44)).contentTransition(.numericText())
                    Text("/100 index").font(AppType.body(13)); Spacer()
                    Text(selected.date, format: .dateTime.hour().minute()).font(AppType.label(13))
                }
                Text(selected.level).font(AppType.label(16))
                Text("An unvalidated comparison of rain, tide and wind. It does not predict the chance of flooding or water depth at your home.").font(AppType.body(12))
                HStack(spacing: 8) {
                    hourButton("Now", target: 0)
                    hourButton("+6 hr", target: 6)
                    hourButton("Peak", target: result.hours.firstIndex(where: { $0.id == result.peak.id }) ?? 0)
                }
                Chart(result.hours) { item in
                    AreaMark(x: .value("Time", item.date), y: .value("Index", item.index)).foregroundStyle(AppPalette.accent.opacity(0.12))
                    LineMark(x: .value("Time", item.date), y: .value("Index", item.index)).foregroundStyle(AppPalette.accent).lineStyle(StrokeStyle(lineWidth: 2.5))
                    if item.id == selected.id {
                        RuleMark(x: .value("Selected time", item.date)).foregroundStyle(AppPalette.ink.opacity(0.25)).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        PointMark(x: .value("Time", item.date), y: .value("Index", item.index)).foregroundStyle(AppPalette.ink).symbolSize(65)
                    }
                }.chartYScale(domain: 0...100).chartXAxis { AxisMarks(values: .stride(by: .hour, count: 6)) { _ in AxisGridLine(); AxisValueLabel(format: .dateTime.hour()) } }
                    .chartXSelection(value: $chartDate)
                    .onChange(of: chartDate) { _, date in
                        guard let date, let nearest = result.hours.indices.min(by: { abs(result.hours[$0].date.timeIntervalSince(date)) < abs(result.hours[$1].date.timeIntervalSince(date)) }) else { return }
                        hour = Double(nearest)
                    }
                    .frame(height: 170).accessibilityLabel("24-hour comparison of rain, tide and wind; not a validated flood forecast")
                Text("Choose a forecast time below, or touch the chart to see that hour.").font(AppType.body(11)).foregroundStyle(AppPalette.ink.opacity(0.65))
                ForecastHourPicker(hours: result.hours, hour: $hour)
                Text("Peak index \(Int(result.peak.index.rounded())) at \(result.peak.date.formatted(date: .omitted, time: .shortened))")
                    .font(AppType.label(12))
            }.padding(18).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 16))
            VStack(spacing: 15) {
                metric("Rain in the following 6 hours", value: String(format: "%.1f mm", selected.rain6hMM), icon: "cloud.rain")
                metric("Mayport astronomical tide", value: String(format: "%+.2f m MHHW", selected.astronomicalTideM), icon: "water.waves")
                metric("Onshore wind component", value: String(format: "%.0f km/h", selected.windKPH * selected.onshore), icon: "wind")
                metric("Extra water above the tide prediction", value: result.observation == nil ? "Not available" : String(format: "%+.2f m", selected.residualM), icon: "waveform.path")
            }.padding(18).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 15))
            Button { showingAR = true } label: {
                HStack { Image(systemName: "arkit"); Text("Place a waterline in your space"); Spacer(); Image(systemName: "arrow.up.right") }
                    .font(AppType.label(14)).padding(18).foregroundStyle(AppPalette.paper).background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 13))
            }.buttonStyle(.plain)
            DisclosureGroup("How this outlook is made") {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Version 1 uses hand-set weights: 50% rain, 35% tide plus water-level residual, 15% onshore wind, with a rain × tide interaction. Inputs are normalized and the result is capped at 100. Residual influence halves approximately every 4.2 hours.")
                    Text("This is not a trained transformer and has no measured forecast accuracy yet. Mayport is a regional reference gauge, not a prediction of water on your street. MHHW is a tidal datum, not height above the ground.")
                    Text(result.sample ? "This example uses synthetic inputs to demonstrate the calculation. It contains no live observations." : "Rain/wind: NWS forecast grid for \(place.name), issued \(result.issued.formatted()). Tide/observation: NOAA station 8720218, metres relative to MHHW. Loaded \(result.loaded.formatted()).")
                    if let observation = result.observation { Text("Preliminary water observation: \(observation.date.formatted()). Tide-only projections do not include future storm surge or runoff.") }
                    else { Text("No fresh observed residual is available. The tide contribution uses astronomical predictions only.") }
                    Text("Always follow official warnings and evacuation orders.")
                    Link("NOAA Mayport station", destination: URL(string: "https://tidesandcurrents.noaa.gov/stationhome.html?id=8720218")!)
                    Link("NWS forecast API", destination: URL(string: "https://www.weather.gov/documentation/services-web-api")!)
                }.font(AppType.body(12)).padding(.top, 12)
            }.font(AppType.label(14))
        }
    }
    private func hourButton(_ title: String, target: Int) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { hour = Double(target); chartDate = nil }
        } label: {
            Text(title).font(AppType.label(12)).frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Int(hour) == target ? AppPalette.paper : AppPalette.ink)
                .background(Int(hour) == target ? AppPalette.accent : AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 8))
        }.buttonStyle(.plain).accessibilityLabel("\(title), outlook hour \(target)")
            .accessibilityAddTraits(Int(hour) == target ? .isSelected : [])
    }
    private func metric(_ title: String, value: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).frame(width: 22).foregroundStyle(AppPalette.accent)
            VStack(alignment: .leading, spacing: 4) { Text(title).font(AppType.body(12)); Text(value).font(AppType.label(17)) }
            Spacer()
        }
    }
}

struct JacksonvilleRiverDrawing: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            for band in 0..<5 {
                var river = Path()
                river.move(to: CGPoint(x: w * 0.10, y: h * (0.7 + Double(band) * 0.055)))
                river.addCurve(to: CGPoint(x: w * 0.94, y: h * (0.8 + Double(band) * 0.03)), control1: CGPoint(x: w * 0.38, y: h * 0.48), control2: CGPoint(x: w * 0.65, y: h * 0.93))
                context.stroke(river, with: .color(AppPalette.accent.opacity(0.2 + Double(band) * 0.08)), lineWidth: 2)
            }
            var bridge = Path(); bridge.move(to: CGPoint(x: w * 0.16, y: h * 0.55)); bridge.addLine(to: CGPoint(x: w * 0.84, y: h * 0.55))
            bridge.move(to: CGPoint(x: w * 0.28, y: h * 0.75)); bridge.addLine(to: CGPoint(x: w * 0.28, y: h * 0.21)); bridge.addLine(to: CGPoint(x: w * 0.72, y: h * 0.21)); bridge.addLine(to: CGPoint(x: w * 0.72, y: h * 0.78))
            for i in 0..<4 {
                let x = w * (0.28 + Double(i) * 0.11)
                bridge.move(to: CGPoint(x: x, y: h * 0.24)); bridge.addLine(to: CGPoint(x: x + w * 0.11, y: h * 0.50))
                bridge.move(to: CGPoint(x: x, y: h * 0.50)); bridge.addLine(to: CGPoint(x: x + w * 0.11, y: h * 0.24))
            }
            context.stroke(bridge, with: .color(AppPalette.accent), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
            context.fill(Path(ellipseIn: CGRect(x: w * 0.78, y: h * 0.08, width: w * 0.15, height: w * 0.15)), with: .color(AppPalette.sand))
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
#Preview { JacksonvilleOutlookView() }


struct ForecastHourPicker: View {
    let hours: [JaxHour]
    @Binding var hour: Double
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Forecast time").font(AppType.label(13))
            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(hours.enumerated()), id: \.element.id) { index, item in
                            Button { hour = Double(index) } label: {
                                VStack(spacing: 4) {
                                    Text(item.date, format: .dateTime.weekday(.abbreviated)).font(AppType.body(10))
                                    Text(item.date, format: .dateTime.hour()).font(AppType.label(13))
                                }.frame(minWidth: 62, minHeight: 52)
                                    .foregroundStyle(Int(hour) == index ? AppPalette.paper : AppPalette.ink)
                                    .background(Int(hour) == index ? AppPalette.accent : AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 9))
                            }.buttonStyle(.plain).id(index)
                                .accessibilityLabel(item.date.formatted(date: .abbreviated, time: .shortened))
                                .accessibilityAddTraits(Int(hour) == index ? .isSelected : [])
                        }
                    }
                }.onChange(of: hour) { _, value in reader.scrollTo(Int(value), anchor: .center) }
            }
        }
    }
}
