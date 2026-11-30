import SwiftUI
import WidgetKit

/// The App Group the app writes the Today snapshot into.
let nefaGroup = "group.com.mofixiu.nefarec"

/// What the app last wrote for the widget (see home_widget_snapshot.dart).
struct TodaySnapshot: Decodable {
  struct Plan: Decodable {
    let eyebrow: String
    let title: String
    let day: String?
    let exercises: Int
    let sets: Int
    let minutes: Int
  }

  struct Active: Decodable {
    let title: String
    let done: Int
    let total: Int
    let startedAt: Double
  }

  struct Week: Decodable {
    let done: Int
    let target: Int
    let endsAt: Double
  }

  struct Last: Decodable {
    let title: String
    let at: Double
  }

  /// The day "today" was worked out for, as yyyy-MM-dd.
  let date: String
  let active: Active?
  let today: Plan?
  let next: Plan?
  let week: Week
  let last: Last?

  static func load() -> TodaySnapshot? {
    guard let json = UserDefaults(suiteName: nefaGroup)?.string(forKey: "today"),
      let data = json.data(using: .utf8)
    else { return nil }
    return try? JSONDecoder().decode(TodaySnapshot.self, from: data)
  }

  /// For the widget gallery, before the app has written anything.
  static let sample = TodaySnapshot(
    date: "", active: nil, today: nil,
    next: Plan(
      eyebrow: "UP NEXT · PUSH PULL LEGS", title: "Push A", day: "DAY 1/3",
      exercises: 6, sets: 18, minutes: 55),
    week: Week(done: 2, target: 4, endsAt: .greatestFiniteMagnitude),
    last: Last(title: "Legs", at: (Date().timeIntervalSince1970 - 2 * 86400) * 1000))
}

struct TodayEntry: TimelineEntry {
  let date: Date
  let snapshot: TodaySnapshot?
}

struct TodayProvider: TimelineProvider {
  func placeholder(in context: Context) -> TodayEntry {
    TodayEntry(date: Date(), snapshot: .sample)
  }

  func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
    completion(TodayEntry(date: Date(), snapshot: TodaySnapshot.load() ?? .sample))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
    let now = Date()
    let snapshot = TodaySnapshot.load()
    // Redraw at midnight: yesterday's plan gives way to the rotation, and on
    // Monday the week starts again. The app writes a fresh snapshot when opened.
    let midnight = Calendar.current.startOfDay(for: now.addingTimeInterval(24 * 3600))
    completion(
      Timeline(
        entries: [
          TodayEntry(date: now, snapshot: snapshot),
          TodayEntry(date: midnight, snapshot: snapshot),
        ], policy: .atEnd))
  }
}

struct TodayWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "NefaToday", provider: TodayProvider()) { entry in
      TodayWidgetView(entry: entry)
    }
    .configurationDisplayName("Today")
    .description("Your next workout, and how your week is going.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}

// MARK: Views

struct TodayWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: TodayEntry

  private var snapshot: TodaySnapshot? { entry.snapshot }

  /// A workout in progress, unless it was started more than 12 hours ago.
  private var active: TodaySnapshot.Active? {
    guard let a = snapshot?.active else { return nil }
    let started = Date(timeIntervalSince1970: a.startedAt / 1000)
    return entry.date.timeIntervalSince(started) < 12 * 3600 ? a : nil
  }

  private var plan: TodaySnapshot.Plan? {
    guard let s = snapshot else { return nil }
    if s.date == dayKey(entry.date), let today = s.today { return today }
    return s.next
  }

  var body: some View {
    Group {
      if family == .systemMedium {
        HStack(alignment: .top, spacing: 14) {
          main.frame(maxWidth: .infinity, alignment: .leading)
          Rectangle().fill(muted.opacity(0.3)).frame(width: 1)
          week.frame(width: 108, alignment: .leading)
        }
      } else {
        main.frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .boardBackground()
  }

  @ViewBuilder private var main: some View {
    VStack(alignment: .leading, spacing: 0) {
      Wordmark()
      if let a = active {
        eyebrow("IN PROGRESS", color: orange).padding(.top, 3)
        Spacer(minLength: 6)
        title(a.title)
        HStack(spacing: 6) {
          Text("\(a.done) of \(a.total) sets")
          Text(Date(timeIntervalSince1970: a.startedAt / 1000), style: .timer)
            .monospacedDigit()
            .foregroundColor(orange)
            .widgetAccentable()
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(muted)
        .padding(.top, 4)
      } else if let p = plan {
        eyebrow(p.eyebrow).padding(.top, 3)
        Spacer(minLength: 6)
        title(p.title)
        if let day = p.day {
          eyebrow(day, color: orange).padding(.top, 4)
        }
        Text("\(p.exercises) exercises · ~\(p.minutes) min")
          .font(.system(size: 12, weight: .semibold))
          .foregroundColor(muted)
          .lineLimit(1)
          .minimumScaleFactor(0.8)
          .padding(.top, 2)
      } else {
        Spacer(minLength: 6)
        title("Paste a routine")
        Text("Your next workout shows up here.")
          .font(.system(size: 12, weight: .semibold))
          .foregroundColor(muted)
          .padding(.top, 4)
      }
    }
  }

  @ViewBuilder private var week: some View {
    let w = snapshot?.week
    // A count from last week reads as zero until the app writes again.
    let current = w.map { entry.date.timeIntervalSince1970 * 1000 < $0.endsAt } ?? false
    let done = current ? (w?.done ?? 0) : 0
    let target = max(1, min(w?.target ?? 3, 7))
    VStack(alignment: .leading, spacing: 0) {
      eyebrow("THIS WEEK")
      HStack(alignment: .firstTextBaseline, spacing: 1) {
        Text("\(done)").foregroundColor(orange).widgetAccentable()
        Text("/\(target)").foregroundColor(cream)
      }
      .font(.system(size: 26, weight: .black, design: .rounded))
      .padding(.top, 2)
      HStack(spacing: 4) {
        ForEach(0..<target, id: \.self) { i in
          Circle()
            .fill(i < done ? orange : muted.opacity(0.35))
            .frame(width: 8, height: 8)
        }
      }
      .padding(.top, 2)
      Spacer(minLength: 6)
      if let last = snapshot?.last {
        eyebrow("LAST")
        Text(last.title)
          .font(.system(size: 13, weight: .bold))
          .foregroundColor(cream)
          .lineLimit(1)
          .padding(.top, 2)
        Text(ago(Date(timeIntervalSince1970: last.at / 1000), from: entry.date))
          .font(.system(size: 11, weight: .semibold))
          .foregroundColor(muted)
      }
    }
  }

  private func eyebrow(_ text: String, color: Color = muted) -> some View {
    Text(text)
      .font(.system(size: 10, weight: .bold))
      .tracking(0.8)
      .foregroundColor(color)
      .lineLimit(1)
  }

  private func title(_ text: String) -> some View {
    Text(text)
      .font(.system(size: 24, weight: .black))
      .foregroundColor(cream)
      .lineLimit(2)
      .minimumScaleFactor(0.7)
      .widgetAccentable()
  }
}

extension View {
  /// The dark scoreboard behind every neFaRec widget.
  @ViewBuilder func boardBackground() -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(board, for: .widget)
    } else {
      padding(16).frame(maxWidth: .infinity, maxHeight: .infinity).background(board)
    }
  }
}

/// "yyyy-MM-dd" in local time, the same key the app writes.
func dayKey(_ date: Date) -> String {
  let f = DateFormatter()
  f.locale = Locale(identifier: "en_US_POSIX")
  f.calendar = Calendar(identifier: .gregorian)
  f.dateFormat = "yyyy-MM-dd"
  return f.string(from: date)
}

/// "today", "yesterday", "Thursday" or "24 Nov".
func ago(_ date: Date, from now: Date) -> String {
  let cal = Calendar.current
  if cal.isDate(date, inSameDayAs: now) { return "today" }
  if let yesterday = cal.date(byAdding: .day, value: -1, to: now),
    cal.isDate(date, inSameDayAs: yesterday)
  {
    return "yesterday"
  }
  let days = cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: now)).day ?? 99
  let f = DateFormatter()
  if days < 7 { f.dateFormat = "EEEE" } else { f.setLocalizedDateFormatFromTemplate("dMMM") }
  return f.string(from: date)
}
