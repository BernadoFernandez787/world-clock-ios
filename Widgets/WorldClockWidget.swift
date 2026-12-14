import WidgetKit
import SwiftUI
import AppIntents

// The widget has its own settings, so it does not require an App Group.
struct WidgetCity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Ciudad"
    static var defaultQuery = WidgetCityQuery()

    let id: String
    let name: String
    let code: String
    let zone: String

    init(_ city: ClockCity) {
        id = city.id
        name = city.name
        code = city.code
        zone = city.zone
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(code) · \(zone)")
    }

    var city: ClockCity { ClockCity(name: name, code: code, zone: zone) }
}

private enum WidgetCatalog {
    static let additional: [ClockCity] = [
        .init(name: "Buenos Aires", code: "BUE", zone: "America/Argentina/Buenos_Aires"),
        .init(name: "Córdoba", code: "COR", zone: "America/Argentina/Cordoba"),
        .init(name: "Londres", code: "LON", zone: "Europe/London"),
        .init(name: "Miami", code: "MIA", zone: "America/New_York"),
        .init(name: "Madrid", code: "MAD", zone: "Europe/Madrid"),
        .init(name: "Sunshine Coast", code: "MCY", zone: "Australia/Brisbane"),
        .init(name: "Auckland", code: "AKL", zone: "Pacific/Auckland"),
        .init(name: "Tokio", code: "TYO", zone: "Asia/Tokyo"),
        .init(name: "Nueva Delhi", code: "DEL", zone: "Asia/Kolkata"),
        .init(name: "Ámsterdam", code: "AMS", zone: "Europe/Amsterdam"),
        .init(name: "Singapur", code: "SIN", zone: "Asia/Singapore"),
        .init(name: "Los Angeles", code: "LAX", zone: "America/Los_Angeles"),
        .init(name: "Dubái", code: "DXB", zone: "Asia/Dubai"),
        .init(name: "Melbourne", code: "MEL", zone: "Australia/Melbourne"),
        .init(name: "Chicago", code: "CHI", zone: "America/Chicago"),
        .init(name: "Barcelona", code: "BCN", zone: "Europe/Madrid"),
        .init(name: "París", code: "PAR", zone: "Europe/Paris"),
        .init(name: "Roma", code: "ROM", zone: "Europe/Rome"),
        .init(name: "Berlín", code: "BER", zone: "Europe/Berlin"),
        .init(name: "Gold Coast", code: "OOL", zone: "Australia/Brisbane"),
        .init(name: "Adelaide", code: "ADL", zone: "Australia/Adelaide"),
        .init(name: "Hong Kong", code: "HKG", zone: "Asia/Hong_Kong")
    ]
    static let featured = ClockCity.defaults + additional
    static let all: [WidgetCity] = {
        let zones = Set(featured.map(\.zone))
        let others = TimeZone.knownTimeZoneIdentifiers.compactMap { zone -> ClockCity? in
            guard !zones.contains(zone), !zone.hasPrefix("Etc/"),
                  zone.contains("/"), let last = zone.split(separator: "/").last else { return nil }
            let name = String(last).replacingOccurrences(of: "_", with: " ")
            return ClockCity(name: name, code: String(name.filter(\.isLetter).prefix(3)).uppercased(), zone: zone)
        }
        return (featured + others).map(WidgetCity.init).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }()
}

struct WidgetCityQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [WidgetCity] {
        identifiers.compactMap { id in WidgetCatalog.all.first { $0.id == id } }
    }
    func suggestedEntities() async throws -> [WidgetCity] { WidgetCatalog.featured.map(WidgetCity.init) }
    func entities(matching string: String) async throws -> [WidgetCity] {
        WidgetCatalog.all.filter { "\($0.name) \($0.code) \($0.zone)".localizedStandardContains(string) }
    }
}

enum LockCityCount: Int, AppEnum {
    case one = 1, two = 2, three = 3, four = 4, five = 5, six = 6
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Cantidad de ciudades"
    static var caseDisplayRepresentations: [LockCityCount: DisplayRepresentation] = [
        .one: "1", .two: "2", .three: "3", .four: "4", .five: "5", .six: "6"
    ]
}

struct LockClockIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Relojes de bloqueo"
    static var description = IntentDescription("Elegí entre una y seis ciudades y el formato de sus nombres.")
    @Parameter(title: "Cantidad de ciudades", default: .three) var count: LockCityCount
    @Parameter(title: "Ciudad 1") var first: WidgetCity?
    @Parameter(title: "Ciudad 2") var second: WidgetCity?
    @Parameter(title: "Ciudad 3") var third: WidgetCity?
    @Parameter(title: "Ciudad 4") var fourth: WidgetCity?
    @Parameter(title: "Ciudad 5") var fifth: WidgetCity?
    @Parameter(title: "Ciudad 6") var sixth: WidgetCity?
    @Parameter(title: "Nombres abreviados", default: false) var abbreviated: Bool

    func cities() -> [ClockCity] {
        let d = ClockCity.defaults
        let now = Date()
        let localOffset = TimeZone.current.secondsFromGMT(for: now)
        var candidates = [d[1], d[2], d[4], d[3], d[5]] + WidgetCatalog.additional + d
        candidates = candidates.filter { $0.timeZone.secondsFromGMT(for: now) != localOffset }
        var seen = Set<String>()
        candidates = candidates.filter { seen.insert($0.id).inserted }
        let selected = Array([first, second, third, fourth, fifth, sixth].prefix(count.rawValue))
        var used = Set(selected.compactMap { $0?.id })
        return selected.enumerated().map { index, choice in
            if let choice = choice { return choice.city }
            let city = candidates.first { !used.contains($0.id) } ?? d[index % d.count]
            used.insert(city.id)
            return city
        }
    }
}

struct HomeClockIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Relojes de inicio"
    static var description = IntentDescription("Elegí las ciudades de este widget. El tamaño determina cuántas se ven.")
    @Parameter(title: "Ciudad 1") var first: WidgetCity?
    @Parameter(title: "Ciudad 2") var second: WidgetCity?
    @Parameter(title: "Ciudad 3") var third: WidgetCity?
    @Parameter(title: "Ciudad 4") var fourth: WidgetCity?
    @Parameter(title: "Ciudad 5") var fifth: WidgetCity?
    @Parameter(title: "Ciudad 6") var sixth: WidgetCity?
    @Parameter(title: "Ciudad 7") var seventh: WidgetCity?
    @Parameter(title: "Ciudad 8") var eighth: WidgetCity?
    @Parameter(title: "Más ciudades (mediano/grande)", default: false) var dense: Bool

    func cities(for family: WidgetFamily) -> [ClockCity] {
        let d = ClockCity.defaults
        let extra = WidgetCatalog.additional
        let fallback: [ClockCity]
        let count: Int
        switch family {
        case .systemSmall:
            fallback = [d[2], d[4]]; count = 2
        case .systemMedium:
            fallback = [d[0], d[1], d[2], d[4], d[3], d[5]]; count = dense ? 6 : 4
        default:
            fallback = d + [extra[2], extra[6]]; count = dense ? 8 : 6
        }
        let selected = [first, second, third, fourth, fifth, sixth, seventh, eighth]
        return (0..<count).map { selected[$0]?.city ?? fallback[$0] }
    }
}

struct ClockEntry: TimelineEntry {
    let date: Date
    let cities: [ClockCity]
    let abbreviated: Bool
}

// The clock text updates independently. The timeline updates the sun/moon and offsets.
private func makeTimeline(cities: [ClockCity], abbreviated: Bool) -> Timeline<ClockEntry> {
    let now = Date()
    let first = (floor(now.timeIntervalSince1970 / 900) + 1) * 900
    var dates = [now]
    dates += (0..<96).map { Date(timeIntervalSince1970: first + Double($0) * 900) }
    // Re-anchor at midnight and at daylight-saving transitions, even
    // when a zone's boundary does not fall on the regular 15-minute grid.
    if let end = dates.last {
        for city in cities {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = city.timeZone
            var day = calendar.startOfDay(for: now)
            while let next = calendar.date(byAdding: .day, value: 1, to: day),
                  next > day, next <= end {
                if next > now { dates.append(next) }
                day = next
            }
            if let transition = city.timeZone.nextDaylightSavingTimeTransition(after: now),
               transition <= end { dates.append(transition) }
        }
    }
    let entries = Set(dates).sorted().map {
        ClockEntry(date: $0, cities: cities, abbreviated: abbreviated)
    }
    return Timeline(entries: entries, policy: .atEnd)
}

struct LockClockProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ClockEntry {
        let d = ClockCity.defaults
        return ClockEntry(date: .now, cities: [d[1], d[2], d[4]], abbreviated: false)
    }
    func snapshot(for configuration: LockClockIntent, in context: Context) async -> ClockEntry {
        ClockEntry(date: .now, cities: configuration.cities(), abbreviated: configuration.abbreviated)
    }
    func timeline(for configuration: LockClockIntent, in context: Context) async -> Timeline<ClockEntry> {
        makeTimeline(cities: configuration.cities(), abbreviated: configuration.abbreviated)
    }
}

struct HomeClockProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ClockEntry {
        ClockEntry(date: .now, cities: HomeClockIntent().cities(for: context.family), abbreviated: true)
    }
    func snapshot(for configuration: HomeClockIntent, in context: Context) async -> ClockEntry {
        ClockEntry(date: .now, cities: configuration.cities(for: context.family), abbreviated: true)
    }
    func timeline(for configuration: HomeClockIntent, in context: Context) async -> Timeline<ClockEntry> {
        makeTimeline(cities: configuration.cities(for: context.family), abbreviated: true)
    }
}

private struct LiveCityTime: View {
    let city: ClockCity
    let date: Date

    // Derive a wall-clock anchor from the city's own local time.
    // Unlike a formatted currentDate, the dynamic duration does not rely
    // on WidgetKit preserving a custom time zone in its archived view.
    private var anchor: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = city.timeZone
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        let seconds = (parts.hour ?? 0) * 3600
            + (parts.minute ?? 0) * 60 + (parts.second ?? 0)
        return Date(timeIntervalSince1970: floor(date.timeIntervalSince1970) - Double(seconds))
    }

    var body: some View {
        let style = Duration.TimeFormatStyle(
            pattern: .hourMinute(padHourToLength: 2, roundSeconds: .down),
            locale: Locale(identifier: "en_GB")
        )
        Text(.durationOffset(to: anchor), format: style)
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
    }
}

private func weekday(_ city: ClockCity, _ date: Date) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = city.timeZone
    let days = ["Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"]
    return "\(days[calendar.component(.weekday, from: date) - 1]) \(calendar.component(.day, from: date))"
}

private func shortDate(_ city: ClockCity, _ date: Date) -> String {
    city.shortDay(date).replacingOccurrences(of: ".", with: "")
}

struct LockClockView: View {
    let entry: ClockEntry
    private var dense: Bool { entry.cities.count > 3 }
    private var columns: Int { dense ? (entry.cities.count == 4 ? 2 : 3) : max(1, entry.cities.count) }
    private var rows: Int { dense ? 2 : 1 }

    var body: some View {
        GeometryReader { geometry in
            let gap: CGFloat = 2
            let width = max(1, (geometry.size.width - CGFloat(columns - 1) * gap) / CGFloat(columns))
            let height = max(1, (geometry.size.height - CGFloat(rows - 1) * gap) / CGFloat(rows))
            VStack(spacing: gap) {
                ForEach(0..<rows, id: \.self) { row in
                    let start = row * columns
                    let end = min(start + columns, entry.cities.count)
                    HStack(spacing: gap) {
                        ForEach(start..<end, id: \.self) { index in
                            cell(entry.cities[index], height: height)
                                .frame(width: width, height: height)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(.primary)
        .containerBackground(for: .widget) { Color.clear }
    }

    private func cell(_ city: ClockCity, height: CGFloat) -> some View {
        let name = entry.abbreviated ? city.code : city.name
        let day = weekday(city, entry.date)
        let difference = city.difference(entry.date)
        let icon = city.isDay(entry.date) ? "sun.max.fill" : "moon.fill"
        return VStack(spacing: dense ? 0 : 1) {
            if dense {
                Text(name)
                    .font(.system(size: min(9, height * 0.27), weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(maxWidth: .infinity)
                LiveCityTime(city: city, date: entry.date)
                    .font(.system(size: min(15, height * 0.40), weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                HStack(spacing: 1) {
                    Text(day)
                    Image(systemName: icon)
                    Text(difference).monospacedDigit()
                }
                .font(.system(size: min(8, height * 0.25), weight: .medium))
                .lineLimit(1).minimumScaleFactor(0.6)
            } else {
                Text(name)
                    .font(.system(size: 10, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.72)
                LiveCityTime(city: city, date: entry.date)
                    .font(.system(size: 19, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                Text(day)
                    .font(.system(size: 10, weight: .medium))
                    .lineLimit(1)
                HStack(spacing: 3) {
                    Image(systemName: icon)
                    Text(difference).monospacedDigit()
                }
                .font(.system(size: 10, weight: .medium))
                .lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct HomeClockView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: ClockEntry
    private var large: Bool { family == .systemLarge }
    private var dense: Bool { family == .systemMedium ? entry.cities.count == 6 : entry.cities.count == 8 }
    private var columns: Int { family == .systemSmall ? 1 : (family == .systemMedium && dense ? 3 : 2) }
    private var rows: Int { max(1, (entry.cities.count + columns - 1) / columns) }
    private var timeSize: CGFloat { large ? (dense ? 31 : 39) : (family == .systemSmall ? 26 : (dense ? 25 : 30)) }
    private var metaSize: CGFloat { large && !dense ? 13 : (dense && !large ? 10 : 11) }
    private var dateSize: CGFloat { large && !dense ? 12 : 10 }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { row in
                if row > 0 { Rectangle().fill(Color.primary.opacity(0.13)).frame(height: 0.5) }
                HStack(spacing: dense && !large ? 8 : 14) {
                    ForEach(0..<columns, id: \.self) { column in
                        let i = row * columns + column
                        if i < entry.cities.count {
                            cell(entry.cities[i])
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(large ? 16 : 12)
        .containerBackground(for: .widget) {
            colorScheme == .dark ? Color(red: 0.065, green: 0.065, blue: 0.073) : Color(red: 0.96, green: 0.96, blue: 0.97)
        }
    }

    private func cell(_ city: ClockCity) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Text(city.code).fontWeight(.semibold).tracking(0.3)
                Spacer(minLength: 0)
                Image(systemName: city.isDay(entry.date) ? "sun.max.fill" : "moon.fill")
                    .foregroundStyle(city.symbolColor(entry.date))
                Text(city.difference(entry.date)).monospacedDigit()
            }
            .font(.system(size: metaSize, weight: .medium))
            .foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.65)
            LiveCityTime(city: city, date: entry.date)
                .font(.system(size: timeSize, weight: .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
                .foregroundStyle(.primary)
            Text(shortDate(city, entry.date))
                .font(.system(size: dateSize)).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct HomeClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "WorldClockWidget", intent: HomeClockIntent.self, provider: HomeClockProvider()) { entry in
            HomeClockView(entry: entry)
        }
        .configurationDisplayName("World Clock · Inicio")
        .description("Dos, cuatro, seis u ocho ciudades configurables.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct LockClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "WorldClockLock", intent: LockClockIntent.self, provider: LockClockProvider()) { entry in
            LockClockView(entry: entry)
        }
        .configurationDisplayName("World Clock · Bloqueo")
        .description("De una a seis ciudades, hora, día, sol o luna y diferencia horaria.")
        .supportedFamilies([.accessoryRectangular])
        .contentMarginsDisabled()
    }
}

@main
struct WorldClockWidgetBundle: WidgetBundle {
    var body: some Widget {
        HomeClockWidget()
        LockClockWidget()
    }
}
