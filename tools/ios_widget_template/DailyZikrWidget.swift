import WidgetKit
import SwiftUI

struct DailyZikrEntry: TimelineEntry {
    let date: Date
    let cityName: String
    let hijriDate: String
    let nextPrayerName: String
    let nextPrayerTime: String
    let targetDate: Date?
    let summaryLine: String
}

struct DailyZikrProvider: TimelineProvider {
    private let suiteName = "group.com.dailyzikr.widgets"

    func placeholder(in context: Context) -> DailyZikrEntry {
        DailyZikrEntry(
            date: Date(),
            cityName: "Daily Zikr",
            hijriDate: "Ramadan 1448 AH",
            nextPrayerName: "Maghrib",
            nextPrayerTime: "6:12 PM",
            targetDate: Date().addingTimeInterval(3600),
            summaryLine: "Fajr 5:02 · Dhuhr 12:18 · Asr 3:44 · Isha 7:42"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyZikrEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyZikrEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> DailyZikrEntry {
        let prefs = UserDefaults(suiteName: suiteName)
        let city = prefs?.string(forKey: "dz_city_name") ?? "Daily Zikr"
        let hijri = prefs?.string(forKey: "dz_hijri_date") ?? ""
        let nextName = prefs?.string(forKey: "dz_next_prayer_name") ?? "Prayer"
        let nextTime = prefs?.string(forKey: "dz_next_prayer_time") ?? "--:--"
        let epochStr = prefs?.string(forKey: "dz_next_prayer_epoch_ms")
        let targetDate = epochStr.flatMap(Double.init).map { Date(timeIntervalSince1970: $0 / 1000.0) }
        let fajr = prefs?.string(forKey: "dz_fajr_time") ?? "--"
        let dhuhr = prefs?.string(forKey: "dz_dhuhr_time") ?? "--"
        let asr = prefs?.string(forKey: "dz_asr_time") ?? "--"
        let maghrib = prefs?.string(forKey: "dz_maghrib_time") ?? "--"
        let isha = prefs?.string(forKey: "dz_isha_time") ?? "--"

        return DailyZikrEntry(
            date: Date(),
            cityName: city,
            hijriDate: hijri,
            nextPrayerName: nextName,
            nextPrayerTime: nextTime,
            targetDate: targetDate,
            summaryLine: "F \(fajr) · D \(dhuhr) · A \(asr) · M \(maghrib) · I \(isha)"
        )
    }
}

struct DailyZikrWidgetEntryView: View {
    var entry: DailyZikrProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(entry.cityName)
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
                Spacer()
                Text(entry.hijriDate)
                    .font(.caption2)
                    .foregroundStyle(Color(red: 0.71, green: 0.55, blue: 0.25))
            }
            HStack(alignment: .firstTextBaseline) {
                Text(entry.nextPrayerName)
                    .font(.headline)
                Spacer()
                Text(entry.nextPrayerTime)
                    .font(.headline.monospacedDigit())
            }
            if let target = entry.targetDate, target > Date() {
                Text(target, style: .timer)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Color(red: 0.11, green: 0.37, blue: 0.26))
            }
            if family != .systemSmall {
                Spacer(minLength: 2)
                Text(entry.summaryLine)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding()
        .containerBackground(for: .widget) {
            Color(red: 0.98, green: 0.97, blue: 0.94)
        }
    }
}

@main
struct DailyZikrWidget: Widget {
    let kind: String = "DailyZikrWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyZikrProvider()) { entry in
            DailyZikrWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Daily Zikr Prayers")
        .description("Shows the next prayer countdown and daily prayer times.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
