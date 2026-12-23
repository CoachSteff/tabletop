import SwiftUI
import TabletopKit

/// How this repo's sprints went over the last 30 days, read from its Done items.
struct DoneStatsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    let stats: DoneStats

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Lead time (median)", value: leadTime)
                    LabeledContent("Closed on the first attempt", value: firstAttempt)
                    LabeledContent("Came from a review", value: stats.fromReview.formatted(.number.locale(locale)))
                } header: {
                    Text("\(stats.count) done in the last \(DoneStats.windowDays) days")
                } footer: {
                    Text(footer)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("How sprints went")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 280)
        #endif
    }

    private var leadTime: String {
        guard let days = stats.medianLeadDays else { return locale.text("No dates") }
        if days == days.rounded() { return locale.text("\(Int(days)) days") }
        return locale.text("\(days.formatted(.number.precision(.fractionLength(1)).locale(locale))) days")
    }

    private var firstAttempt: String {
        switch stats.firstAttempt {
        case .notTracked: locale.text("Not tracked")
        case .share(let first, let tracked): locale.text("\(first) of \(tracked)")
        }
    }

    private var footer: String {
        var lines = [locale.text("Lead time runs from the Added date to the Done date.")]
        if stats.skipped > 0 {
            lines.append(locale.text("\(stats.skipped) skipped for lead time: no usable Added date."))
        }
        if case .notTracked = stats.firstAttempt {
            lines.append(locale.text("First attempts show once Done items carry attempts."))
        }
        if stats.undated > 0 {
            lines.append(locale.text("\(stats.undated) Done items have no Done date and are left out."))
        }
        return lines.joined(separator: " ")
    }
}
