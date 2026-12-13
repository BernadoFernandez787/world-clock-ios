import Foundation
import SwiftUI

struct ClockCity: Identifiable, Codable, Hashable {
    let name: String
    let code: String
    let zone: String

    var id: String { "\(name)|\(zone)" }
    var timeZone: TimeZone { TimeZone(identifier: zone) ?? .current }

    private func format(_ date: Date, pattern: String, locale: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: locale)
        formatter.timeZone = timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    func time(_ date: Date = Date()) -> String {
        format(date, pattern: "HH:mm", locale: "en_GB")
    }

    func day(_ date: Date = Date()) -> String {
        let value = format(date, pattern: "EEEE d 'de' MMMM", locale: "es_AR")
        return value.prefix(1).uppercased() + String(value.dropFirst())
    }

    func shortDay(_ date: Date = Date()) -> String {
        let value = format(date, pattern: "EEE d MMM", locale: "es_AR")
        return value.prefix(1).uppercased() + String(value.dropFirst())
    }

    func difference(_ date: Date = Date()) -> String {
        let minutes = (timeZone.secondsFromGMT(for: date) - TimeZone.current.secondsFromGMT(for: date)) / 60
        guard minutes != 0 else { return "0h" }
        let sign = minutes > 0 ? "+" : "-"
        let hours = abs(minutes) / 60
        let remaining = abs(minutes) % 60
        return remaining == 0 ? "\(sign)\(hours)h" : "\(sign)\(hours)h\(remaining)m"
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
        isDay(date) ? .orange : .cyan
    }

    static let defaults: [ClockCity] = [
        .init(name: "Mar del Plata", code: "MDQ", zone: "America/Argentina/Buenos_Aires"),
        .init(name: "New York", code: "NYC", zone: "America/New_York"),
        .init(name: "Leiden", code: "LID", zone: "Europe/Amsterdam"),
        .init(name: "Perth", code: "PER", zone: "Australia/Perth"),
        .init(name: "Brisbane", code: "BNE", zone: "Australia/Brisbane"),
        .init(name: "Sydney", code: "SYD", zone: "Australia/Sydney")
    ]
}
