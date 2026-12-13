import SwiftUI

@main
struct WorldClockApp: App {
    var body: some Scene {
        WindowGroup {
            WorldClockView()
                .preferredColorScheme(.dark)
        }
    }
}

struct WorldClockView: View {

    let cities = ClockCity.defaults

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {

                    VStack(alignment: .leading, spacing: 5) {
                        Text("WORLD CLOCK")
                            .font(.system(size: 12, weight: .semibold))
                            .tracking(4)
                            .foregroundStyle(.gray)

                        Text("Horarios")
                            .font(.system(size: 38, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    VStack(spacing: 0) {
                        ForEach(cities) { city in

                            CityRow(city: city, date: context.date)

                            if city.id != cities.last?.id {
                                Divider()
                                    .overlay(Color.white.opacity(0.08))
                            }
                        }
                    }
                }
                .padding(24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
        }
    }
}

struct CityRow: View {

    let city: ClockCity
    let date: Date

    var body: some View {

        HStack(alignment: .center, spacing: 14) {

            VStack(alignment: .leading, spacing: 6) {

                Text(city.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)

                Text(city.day(date))
                    .font(.system(size: 12))
                    .foregroundStyle(.gray)

                Text(city.difference(date))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(
                        city.difference(date) == "0h"
                        ? Color.green : Color.gray
                    )
            }

            Spacer()

            Text(city.time(date))
                .font(.system(size: 42, weight: .light))
                .monospacedDigit()
                .foregroundStyle(.white)

            Image(systemName: city.symbol(date))
                .font(.system(size: 18))
                .foregroundStyle(city.symbolColor(date))
                .frame(width: 25)
        }
        .padding(.vertical, 22)
    }
}
