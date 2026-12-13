import Foundation
import SwiftUI

struct ClockCity: Identifiable, Codable, Hashable {

    let name: String
    let code: String
    let zone: String

    var id: String { zone }

    var timeZone: TimeZone {
        TimeZone(identifier: zone) ?? .current
    }

    func time(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    func day(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_AR")
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEEE d 'de' MMMM"
        return formatter.string(from: date).capitalized
    }

    func shortDay(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_AR")
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEE d MMM"
        return formatter.string(from: date).capitalized
    }

    func difference(_ date: Date = Date()) -> String {
        let local = TimeZone.current.secondsFromGMT(for: date)
        let remote = timeZone.secondsFromGMT(for: date)
        let minutes = (remote - local) / 60

        if minutes == 0 {
            return "0h"
        }

        let sign = minutes > 0 ? "+" : "-"
        let hours = abs(minutes) / 60
        let remaining = abs(minutes) % 60

        if remaining == 0 {
            return "\(sign)\(hours)h"
        }

        return "\(sign)\(hours)h\(remaining)m"
    }

    func isDay(_ date: Date = Date()) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let hour = calendar.component(.hour, from: date)

        return hour >= 6 && hour < 18
    }

    func symbol(_ date: Date = Date()) -> String {
        isDay(date) ? "sun.max.fill" : "moon.stars.fill"
    }

    func symbolColor(_ date: Date = Date()) -> Color {
        isDay(date) ? .yellow : .cyan
    }

    static let defaults: [ClockCity] = [
        ClockCity(
            name: "Mar del Plata",
            code: "MDQ",
            zone: "America/Argentina/Buenos_Aires"
        ),
        ClockCity(
            name: "New York",
            code: "NYC",
            zone: "America/New_York"
        ),
        ClockCity(
            name: "Leiden",
            code: "LID",
            zone: "Europe/Amsterdam"
        ),
        ClockCity(
            name: "Perth",
            code: "PER",
            zone: "Australia/Perth"
        ),
        ClockCity(
            name: "Brisbane",
            code: "BNE",
            zone: "Australia/Brisbane"
        ),
        ClockCity(
            name: "Sydney",
            code: "SYD",
            zone: "Australia/Sydney"
        )
    ]
}
