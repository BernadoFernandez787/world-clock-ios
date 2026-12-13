import WidgetKit
import SwiftUI

struct ClockEntry: TimelineEntry {
    let date: Date
}

struct ClockProvider: TimelineProvider {

    func placeholder(in context: Context) -> ClockEntry {
        ClockEntry(date: .now)
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (ClockEntry) -> Void
    ) {
        completion(ClockEntry(date: .now))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<ClockEntry>) -> Void
    ) {
        let now = Date()
        let calendar = Calendar.current

        let start = calendar.dateInterval(
            of: .hour,
            for: now
        )?.start ?? now

        var entries = [ClockEntry(date: now)]

        for hour in 1...24 {
            let date = start.addingTimeInterval(
                Double(hour) * 3600
            )

            entries.append(ClockEntry(date: date))
        }

        completion(
            Timeline(entries: entries, policy: .atEnd)
        )
    }
}

struct LiveCityTime: View {

    let city: ClockCity

    var body: some View {
        Text(Date(), style: .time)
            .environment(\.timeZone, city.timeZone)
            .environment(\.locale, Locale(identifier: "en_GB"))
            .monospacedDigit()
            .lineLimit(1)
    }
}

struct WorldClockWidgetView: View {

    @Environment(\.widgetFamily) var family

    let entry: ClockEntry
    let cities = ClockCity.defaults

    var body: some View {
        Group {
            switch family {

            case .accessoryCircular:
                circularWidget

            case .accessoryRectangular:
                rectangularWidget

            case .systemSmall:
                homeWidget(count: 2)

            case .systemMedium:
                homeWidget(count: 4)

            case .systemLarge:
                homeWidget(count: 6)

            default:
                homeWidget(count: 2)
            }
        }
        .containerBackground(for: .widget) {
            Color.black
        }
    }

    var circularWidget: some View {

        let city = cities[4]

        return VStack(spacing: 2) {

            Text(city.code)
                .font(.system(size: 10, weight: .semibold))

            LiveCityTime(city: city)
                .font(.system(size: 18, weight: .bold))
                .minimumScaleFactor(0.5)

            HStack(spacing: 3) {
                Image(systemName: city.symbol(entry.date))

                Text(city.difference(entry.date))
            }
            .font(.system(size: 10))
        }
        .widgetAccentable()
    }

    var rectangularWidget: some View {

        HStack(spacing: 7) {

            ForEach([cities[1], cities[2], cities[4]]) { city in

                VStack(spacing: 2) {

                    Text(city.code)
                        .font(.system(size: 10, weight: .semibold))

                    LiveCityTime(city: city)
                        .font(.system(size: 17, weight: .bold))

                    HStack(spacing: 2) {
                        Image(systemName: city.symbol(entry.date))
                        Text(city.difference(entry.date))
                    }
                    .font(.system(size: 9))

                    Text(city.shortDay(entry.date))
                        .font(.system(size: 8))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
            }
        }
    }

    func homeWidget(count: Int) -> some View {

        GeometryReader { geometry in

            let columns = family == .systemSmall ? 1 : 2

            let rows = (count + columns - 1) / columns

            let grid = Array(
                repeating: GridItem(.flexible(), spacing: 10),
                count: columns
            )

            LazyVGrid(columns: grid, spacing: 4) {

                ForEach(Array(cities.prefix(count))) { city in

                    cityCard(city)
                        .frame(
                            height: max(
                                30,
                                (geometry.size.height
                                 - CGFloat(rows - 1) * 4)
                                / CGFloat(rows)
                            )
                        )
                }
            }
        }
    }

    func cityCard(_ city: ClockCity) -> some View {

        VStack(alignment: .leading, spacing: 3) {

            HStack {

                Text(city.code)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.gray)

                Spacer(minLength: 2)

                Image(systemName: city.symbol(entry.date))
                    .font(.system(size: 11))
                    .foregroundStyle(city.symbolColor(entry.date))

                Text(city.difference(entry.date))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.gray)
            }

            LiveCityTime(city: city)
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.5)

            Text(city.shortDay(entry.date))
                .font(.system(size: 10))
                .foregroundStyle(.gray)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@main
struct WorldClockWidget: Widget {

    let kind = "WorldClockWidget"

    var body: some WidgetConfiguration {

        StaticConfiguration(
            kind: kind,
            provider: ClockProvider()
        ) { entry in

            WorldClockWidgetView(entry: entry)
        }
        .configurationDisplayName("World Clock")
        .description("Horarios mundiales y diferencias horarias.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryCircular,
            .accessoryRectangular
        ])
    }
}
