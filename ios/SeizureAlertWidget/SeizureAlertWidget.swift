import SwiftUI
import WidgetKit

private let appGroupId = "group.com.darren.potts.seizureApp"
private let widgetKind = "SeizureAlertWidget"

struct SafetyEntry: TimelineEntry {
    let date: Date
    let title: String
    let detail: String
    let updated: String
    let actionLabel: String
    let actionURL: URL
}

struct SafetyProvider: TimelineProvider {
    func placeholder(in context: Context) -> SafetyEntry {
        entry(
            title: "All clear",
            detail: "Your circle is ready.",
            updated: "Open the app to update",
            actionLabel: "SOS",
            actionURI: "seizurealert://widget/sos"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (SafetyEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SafetyEntry>) -> Void) {
        completion(Timeline(entries: [currentEntry()], policy: .never))
    }

    private func currentEntry() -> SafetyEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        return entry(
            title: defaults?.string(forKey: "widget_title") ?? "Sign in required",
            detail: defaults?.string(forKey: "widget_detail") ?? "Open the app to continue.",
            updated: defaults?.string(forKey: "widget_updated") ?? "Not updated yet",
            actionLabel: defaults?.string(forKey: "widget_action_label") ?? "OPEN",
            actionURI: defaults?.string(forKey: "widget_action_uri") ?? "seizurealert://widget/openApp"
        )
    }

    private func entry(
        title: String,
        detail: String,
        updated: String,
        actionLabel: String,
        actionURI: String
    ) -> SafetyEntry {
        SafetyEntry(
            date: Date(),
            title: title,
            detail: detail,
            updated: updated,
            actionLabel: actionLabel,
            actionURL: URL(string: actionURI) ?? URL(string: "seizurealert://widget/openApp")!
        )
    }
}

struct SeizureAlertWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    let entry: SafetyEntry

    private var isDark: Bool { colorScheme == .dark }
    private var surface: Color { isDark ? color(0x262B33) : color(0xE6EAF0) }
    private var well: Color { isDark ? color(0x20242B) : color(0xDCE1E8) }
    private var highlight: Color { isDark ? color(0x353C47) : color(0xF7F9FC) }
    private var shadow: Color { isDark ? color(0x161A20) : color(0xBEC6D2) }
    private var ink: Color { isDark ? color(0xE6EAF0) : color(0x232A35) }
    private var muted: Color { isDark ? color(0xB4BCC9) : color(0x3E4654) }
    private var isSosAction: Bool { entry.actionLabel == "SOS" }

    var body: some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(surface, for: .widget)
        } else {
            content.padding(12).background(surface)
        }
    }

    private var content: some View {
        VStack(spacing: 8) {
            Text(entry.title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            ZStack {
                Circle()
                    .fill(diagonalGradient([shadow, well, highlight]))
                Circle()
                    .inset(by: 8)
                    .fill(diagonalGradient(isSosAction
                        ? [color(0xE04550), color(0xD0303D), color(0xAE2430)]
                        : [highlight, surface, well]))
                    .shadow(color: shadow, radius: 3, x: 2, y: 2)
                    .shadow(color: highlight.opacity(0.7), radius: 3, x: -2, y: -2)
                Text(entry.actionLabel)
                    .font(.system(size: entry.actionLabel == "SOS" ? 31 : 20, weight: .bold))
                    .tracking(entry.actionLabel == "SOS" ? 2 : 0)
                    .foregroundColor(isSosAction ? .white : ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .padding(.horizontal, 15)
            }
            .aspectRatio(1, contentMode: .fit)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(entry.actionLabel). \(entry.title). \(entry.detail)")

            Text(entry.updated)
                .font(.system(size: 10))
                .foregroundColor(muted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .widgetURL(entry.actionURL)
    }

    private func diagonalGradient(_ colors: [Color]) -> LinearGradient {
        LinearGradient(gradient: Gradient(colors: colors), startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private func color(_ hex: UInt32) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

@main
struct SeizureAlertWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: widgetKind, provider: SafetyProvider()) { entry in
            SeizureAlertWidgetView(entry: entry)
        }
        .configurationDisplayName("Seizure Alert")
        .description("Current safety state and SOS shortcut")
        .supportedFamilies([.systemSmall])
    }
}
