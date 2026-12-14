import SwiftUI
import Foundation

// All rows share the same absolute instants. The reference is the device's
// automatically updating time zone, never a fixed city or a GPS permission.
struct ClockDayWindow: Equatable {
    let start: Date
    let end: Date
    let zone: TimeZone

    init(containing date: Date, zone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let interval = calendar.dateInterval(of: .day, for: date)
        start = interval?.start ?? calendar.startOfDay(for: date)
        end = interval?.end ?? calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86400)
        self.zone = zone
    }

    var duration: TimeInterval { end.timeIntervalSince(start) }
    var lastMinute: Double { max(1, floor(duration / 60) - 1) }
    var calendar: Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = zone
        return result
    }

    func fraction(_ date: Date) -> Double {
        max(0, min(1, date.timeIntervalSince(start) / duration))
    }

    func date(atMinute minute: Double) -> Date {
        start.addingTimeInterval(max(0, min(lastMinute, minute.rounded())) * 60)
    }

    func date(atFraction fraction: Double) -> Date {
        date(atMinute: max(0, min(1, fraction)) * duration / 60)
    }

    func moving(_ date: Date, byDays days: Int) -> Date {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let target = calendar.date(byAdding: .day, value: days, to: start) ?? start
        let next = ClockDayWindow(containing: target, zone: zone)
        let result = calendar.date(bySettingHour: components.hour ?? 0,
                                   minute: components.minute ?? 0,
                                   second: 0, of: target) ?? target
        return min(max(result, next.start), next.end.addingTimeInterval(-60))
    }

    var ticks: [(label: String, position: Double)] {
        var result: [(String, Double)] = [("00", 0)]
        for hour in [6, 12, 18] {
            if let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: start), date < end {
                result.append((String(format: "%02d", hour), fraction(date)))
            }
        }
        result.append(("24", 1))
        return result
    }
}

struct DayBand: Equatable {
    let from: Double
    let to: Double
    let daylight: Bool

    // Sample at one-minute resolution, merging adjacent minutes. This also
    // handles fractional offsets and daylight-saving changes in remote zones.
    static func make(window: ClockDayWindow, zone: TimeZone) -> [DayBand] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        func daylight(at date: Date) -> Bool {
            let hour = calendar.component(.hour, from: date)
            return hour >= 6 && hour < 18
        }
        var bands: [DayBand] = []
        var boundary = 0.0
        var last = daylight(at: window.start)
        var seconds = 60.0
        while seconds < window.duration {
            let next = daylight(at: window.start.addingTimeInterval(seconds))
            if next != last {
                let position = seconds / window.duration
                bands.append(DayBand(from: boundary, to: position, daylight: last))
                boundary = position
                last = next
            }
            seconds += 60
        }
        bands.append(DayBand(from: boundary, to: 1, daylight: last))
        return bands
    }
}

private enum ClockPalette {
    static let day = Color(red: 244.0 / 255, green: 223.0 / 255, blue: 140.0 / 255)
    static let night = Color(red: 139.0 / 255, green: 169.0 / 255, blue: 201.0 / 255)
}

struct ClockTimelineView: View {
    let cities: [ClockCity]
    @Binding var selection: Date?

    var body: some View {
        TimelineView(.everyMinute) { context in
            let localZone = TimeZone.autoupdatingCurrent
            let selected = selection ?? context.date
            let window = ClockDayWindow(containing: selected, zone: localZone)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    dateNavigation(selected: selected, window: window)
                    Divider()
                    reference(selected: selected, zone: localZone)
                    TimelineRows(cities: cities, selected: selected, window: window) { date in
                        selection = date
                    }
                    controls(selected: selected, window: window)
                    legend
                    Text("Día y noche aproximados: 06:00–18:00. El eje usa la hora local del iPhone.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if abs(window.duration - 86400) > 1 {
                        Text("Este día tiene \(Int(window.duration / 3600)) horas por el cambio de horario.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }
    }

    private func dateNavigation(selected: Date, window: ClockDayWindow) -> some View {
        HStack(spacing: 8) {
            iconButton("chevron.left", label: "Día anterior") {
                selection = window.moving(selected, byDays: -1)
            }
            Spacer(minLength: 0)
            Text(format(selected, zone: window.zone, pattern: "EEEE d 'de' MMMM").capitalizedFirst)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            iconButton("chevron.right", label: "Día siguiente") {
                selection = window.moving(selected, byDays: 1)
            }
        }
    }

    private func reference(selected: Date, zone: TimeZone) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Hora local del iPhone")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(format(selected, zone: zone, pattern: "HH:mm"))
                    .font(.system(size: 39, weight: .regular, design: .rounded))
                    .monospacedDigit()
                HStack(spacing: 5) {
                    if selection == nil {
                        Circle().fill(Color.green).frame(width: 6, height: 6)
                    }
                    Text(selection == nil ? "Ahora · en vivo" : "Explorando otro horario")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 4)
            Button {
                selection = nil
            } label: {
                Text("Volver a ahora")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private func controls(selected: Date, window: ClockDayWindow) -> some View {
        let minute = max(0, min(window.lastMinute, floor(selected.timeIntervalSince(window.start) / 60)))
        return VStack(spacing: 4) {
            HStack(spacing: 10) {
                iconButton("minus", label: "Retroceder 15 minutos") {
                    selection = window.date(atMinute: minute - 15)
                }
                Slider(value: Binding(get: { minute }, set: { selection = window.date(atMinute: $0) }),
                       in: 0...window.lastMinute, step: 1)
                    .tint(.primary)
                    .accessibilityLabel("Hora seleccionada")
                    .accessibilityValue(format(selected, zone: window.zone, pattern: "HH:mm"))
                iconButton("plus", label: "Avanzar 15 minutos") {
                    selection = window.date(atMinute: minute + 15)
                }
            }
            Text("Deslizá el cursor o arrastrá sobre las barras.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        }
    }

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem("Día", color: ClockPalette.day, width: 12)
            legendItem("Noche", color: ClockPalette.night, width: 12)
            legendItem("Hora seleccionada", color: .primary, width: 2)
            Spacer(minLength: 0)
        }
    }

    private func legendItem(_ title: String, color: Color, width: CGFloat) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: width, height: 12)
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
    }

    private func iconButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .background(Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct TimelineRows: View {
    let cities: [ClockCity]
    let selected: Date
    let window: ClockDayWindow
    let onSelect: (Date) -> Void
    private let rowHeight: CGFloat = 59
    private let axisHeight: CGFloat = 24
    private let gap: CGFloat = 8

    var body: some View {
        GeometryReader { geometry in
            let left: CGFloat = geometry.size.width < 325 ? 76 : 94
            let right: CGFloat = geometry.size.width < 325 ? 53 : 62
            let plot = max(1, geometry.size.width - left - right - gap * 2)
            VStack(spacing: 0) {
                HStack(spacing: gap) {
                    Text("Ciudad").frame(width: left, alignment: .leading)
                    tickLabels(width: plot).frame(width: plot, height: axisHeight)
                    Text("Hora local").lineLimit(1).minimumScaleFactor(0.8).frame(width: right, alignment: .trailing)
                }
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .frame(height: axisHeight)
                ZStack(alignment: .topLeading) {
                    VStack(spacing: 0) {
                        ForEach(cities) { city in
                            HStack(spacing: gap) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(city.name).font(.system(size: 13, weight: .semibold))
                                        .lineLimit(2).minimumScaleFactor(0.8)
                                    Text(city.difference(selected)).font(.caption2).foregroundStyle(.secondary).monospacedDigit()
                                }
                                .frame(width: left, alignment: .leading)
                                DayBar(window: window, zone: city.timeZone)
                                    .equatable()
                                    .frame(width: plot, height: 24)
                                    .accessibilityHidden(true)
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(city.time(selected))
                                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                                    HStack(spacing: 3) {
                                        Image(systemName: city.symbol(selected)).foregroundStyle(city.symbolColor(selected))
                                        Text(dayLabel(selected, zone: city.timeZone)).foregroundStyle(.secondary)
                                    }
                                    .font(.system(size: 10, weight: .medium))
                                    .lineLimit(1).minimumScaleFactor(0.65)
                                }
                                .frame(width: right, alignment: .trailing)
                            }
                            .frame(height: rowHeight)
                            .overlay(alignment: .bottom) {
                                if city.id != cities.last?.id { Divider().opacity(0.7) }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .frame(width: plot, height: rowHeight * CGFloat(cities.count))
                        .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .local)
                            .onChanged { value in
                                onSelect(window.date(atFraction: Double(value.location.x / plot)))
                            })
                        .offset(x: left + gap)
                        .accessibilityHidden(true)
                    VStack(spacing: 0) {
                        Circle().fill(Color.primary).frame(width: 8, height: 8)
                        Rectangle().fill(Color.primary).frame(width: 2)
                    }
                    .frame(width: 8, height: rowHeight * CGFloat(cities.count) + 5)
                    .offset(x: left + gap + plot * CGFloat(window.fraction(selected)) - 4, y: -5)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
        }
        .frame(height: axisHeight + rowHeight * CGFloat(cities.count))
    }

    private func tickLabels(width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(window.ticks.enumerated()), id: \.offset) { _, tick in
                Text(tick.label)
                    .font(.system(size: 9).monospacedDigit())
                    .frame(width: 18)
                    .position(x: max(9, min(width - 9, width * CGFloat(tick.position))), y: axisHeight / 2)
            }
        }
    }
}

private struct DayBar: View, Equatable {
    let window: ClockDayWindow
    let zone: TimeZone

    var body: some View {
        let bands = DayBand.make(window: window, zone: zone)
        Canvas { context, size in
            for band in bands {
                let rect = CGRect(x: size.width * CGFloat(band.from), y: 0,
                                  width: size.width * CGFloat(band.to - band.from), height: size.height)
                context.fill(Path(rect), with: .color(band.daylight ? ClockPalette.day : ClockPalette.night))
            }
            for tick in window.ticks.dropFirst().dropLast() {
                let x = size.width * CGFloat(tick.position)
                let line = CGRect(x: x, y: 0, width: 0.8, height: size.height)
                context.fill(Path(line), with: .color(.white.opacity(0.45)))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 5))
    }
}

private func format(_ date: Date, zone: TimeZone, pattern: String) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "es_AR")
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.timeZone = zone
    formatter.dateFormat = pattern
    return formatter.string(from: date)
}

private func dayLabel(_ date: Date, zone: TimeZone) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    let days = ["Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"]
    return "\(days[calendar.component(.weekday, from: date) - 1]) \(calendar.component(.day, from: date))"
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + String(dropFirst()) }
}
