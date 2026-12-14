import SwiftUI

@main
struct WorldClockApp: App {
    var body: some Scene {
        WindowGroup { WorldClockView() }
    }
}

struct WorldClockView: View {
    @AppStorage("worldClock.selectedCities.v1") private var savedCities = Data()
    @State private var showingPicker = false
    @State private var editMode: EditMode = .inactive
    @State private var mode: DisplayMode = .list
    @State private var chartSelection: Date?

    private enum DisplayMode: Hashable { case list, chart }

    private var cities: [ClockCity] {
        (try? JSONDecoder().decode([ClockCity].self, from: savedCities)) ?? ClockCity.defaults
    }

    private func save(_ cities: [ClockCity]) {
        if let data = try? JSONEncoder().encode(cities) {
            savedCities = data
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                Picker("Vista", selection: $mode) {
                    Label("Lista", systemImage: "list.bullet").tag(DisplayMode.list)
                    Label("Gráfico", systemImage: "chart.bar.xaxis").tag(DisplayMode.chart)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)

                if cities.isEmpty {
                    ContentUnavailableView("Sin ciudades", systemImage: "clock", description: Text("Tocá + para agregar una ciudad."))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if mode == .list {
                    cityList
                } else {
                    ClockTimelineView(cities: cities, selection: $chartSelection)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .onChange(of: mode) { _, newMode in
                if newMode == .chart { editMode = .inactive }
            }
            .sheet(isPresented: $showingPicker) {
                CityPicker(selected: Set(cities.map(\.id))) { city in
                    if !cities.contains(where: { $0.id == city.id }) {
                        save(cities + [city])
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("World Clock")
                .font(.largeTitle.weight(.bold))
                .tracking(-0.7)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 4)
            Button {
                if mode == .chart { mode = .list }
                withAnimation(.easeInOut(duration: 0.2)) {
                    editMode = editMode.isEditing ? .inactive : .active
                }
            } label: {
                headerIcon(editMode.isEditing ? "checkmark" : "pencil", emphasized: editMode.isEditing)
            }
            .buttonStyle(.plain)
            .disabled(cities.isEmpty)
            .opacity(cities.isEmpty ? 0.4 : 1)
            .accessibilityLabel(editMode.isEditing ? "Terminar edición" : "Editar ciudades")

            Button { showingPicker = true } label: {
                headerIcon("plus", emphasized: false)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Agregar ciudad")
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 16)
    }

    private func headerIcon(_ icon: String, emphasized: Bool) -> some View {
        Image(systemName: icon)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(emphasized ? Color(uiColor: .systemBackground) : Color.primary)
            .frame(width: 44, height: 44)
            .background {
                Circle().fill(emphasized ? Color.primary : Color(uiColor: .secondarySystemGroupedBackground))
            }
            .overlay {
                Circle().strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            }
    }

    private var cityList: some View {
        List {
            ForEach(cities) { city in
                TimelineView(.everyMinute) { context in
                    CityRow(city: city, date: context.date)
                }
            }
            .onDelete { offsets in
                var updated = cities
                updated.remove(atOffsets: offsets)
                save(updated)
            }
            .onMove { offsets, destination in
                var updated = cities
                updated.move(fromOffsets: offsets, toOffset: destination)
                save(updated)
            }
        }
        .listStyle(.insetGrouped)
        .environment(\.editMode, $editMode)
    }
}

struct CityRow: View {
    let city: ClockCity
    let date: Date

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(city.name)
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
                Text(city.day(date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(city.time(date))
                    .font(.system(size: 32, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 5) {
                    Image(systemName: city.symbol(date))
                        .foregroundStyle(city.symbolColor(date))
                    Text(city.difference(date))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct CityPicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    let selected: Set<String>
    let onSelect: (ClockCity) -> Void
    private let catalog = ClockCity.catalog

    private var results: [ClockCity] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return catalog }
        return catalog.filter {
            "\($0.name) \($0.code) \($0.zone.replacingOccurrences(of: "_", with: " "))"
                .localizedStandardContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            List(results) { city in
                Button {
                    onSelect(city)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(city.name).foregroundStyle(Color.primary)
                            Text(city.zone.replacingOccurrences(of: "_", with: " "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if selected.contains(city.id) {
                            Image(systemName: "checkmark").foregroundStyle(.secondary)
                        }
                    }
                }
                .disabled(selected.contains(city.id))
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Buscar ciudad")
            .navigationTitle("Agregar ciudad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
}

private extension ClockCity {
    static var catalog: [ClockCity] {
        let additional: [ClockCity] = [
            .init(name: "Buenos Aires", code: "BUE", zone: "America/Argentina/Buenos_Aires"),
            .init(name: "Córdoba", code: "COR", zone: "America/Argentina/Cordoba"),
            .init(name: "Miami", code: "MIA", zone: "America/New_York"),
            .init(name: "Los Angeles", code: "LAX", zone: "America/Los_Angeles"),
            .init(name: "Chicago", code: "CHI", zone: "America/Chicago"),
            .init(name: "Londres", code: "LON", zone: "Europe/London"),
            .init(name: "Ámsterdam", code: "AMS", zone: "Europe/Amsterdam"),
            .init(name: "Madrid", code: "MAD", zone: "Europe/Madrid"),
            .init(name: "Barcelona", code: "BCN", zone: "Europe/Madrid"),
            .init(name: "París", code: "PAR", zone: "Europe/Paris"),
            .init(name: "Roma", code: "ROM", zone: "Europe/Rome"),
            .init(name: "Berlín", code: "BER", zone: "Europe/Berlin"),
            .init(name: "Melbourne", code: "MEL", zone: "Australia/Melbourne"),
            .init(name: "Gold Coast", code: "OOL", zone: "Australia/Brisbane"),
            .init(name: "Sunshine Coast", code: "MCY", zone: "Australia/Brisbane"),
            .init(name: "Adelaide", code: "ADL", zone: "Australia/Adelaide"),
            .init(name: "Auckland", code: "AKL", zone: "Pacific/Auckland"),
            .init(name: "Tokio", code: "TYO", zone: "Asia/Tokyo"),
            .init(name: "Singapur", code: "SIN", zone: "Asia/Singapore"),
            .init(name: "Hong Kong", code: "HKG", zone: "Asia/Hong_Kong"),
            .init(name: "Dubái", code: "DXB", zone: "Asia/Dubai")
        ]
        let preferred = defaults + additional
        let knownZones = Set(preferred.map(\.zone))
        let generated = TimeZone.knownTimeZoneIdentifiers.compactMap { zone -> ClockCity? in
            guard !knownZones.contains(zone),
                  !zone.hasPrefix("Etc/"),
                  let last = zone.split(separator: "/").last,
                  zone.contains("/") else { return nil }
            let name = String(last).replacingOccurrences(of: "_", with: " ")
            let code = String(name.filter { $0.isLetter }.prefix(3)).uppercased()
            return ClockCity(name: name, code: code, zone: zone)
        }
        return (preferred + generated).sorted {
            if $0.name == $1.name { return $0.zone < $1.zone }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
}
