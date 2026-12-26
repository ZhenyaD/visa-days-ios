import SwiftUI
import VisaDaysCore

struct AreaDetailView: View {
    let area: VisaArea

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let ledger = model.ledger
        let stay = ledger.currentArea?.id == area.id ? ledger.currentStay : nil
        let allowance = ledger.allowance(in: area)

        VStack(spacing: 0) {
            SheetHeader(close: { dismiss() }) {
                Flag(code: area.flagCode)
                Text(area.name)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(headline(stay: stay, allowance: allowance))
                        .font(.title3)
                        .padding(.top, 10)
                        .padding(.bottom, 22)
                    line("Days allowed", "\(stay?.allowed ?? area.daysAllowed)")
                    line("Days used", "\(stay?.used ?? allowance.used)")
                    line("Rule", area.ruleText)
                    if stay?.hasVisa == true {
                        line("Electronic visa", "This stay only")
                    }
                    if let condition = area.condition {
                        line("Condition", condition)
                    }
                    Link(destination: area.sourceUrl) {
                        HStack {
                            Text("Official source").foregroundStyle(Theme.mute)
                            Spacer()
                            Text("Open").fontWeight(.medium).underline()
                        }
                        .padding(.vertical, 15)
                        .contentShape(.rect)
                    }
                    .topLine()
                    line("Last checked", area.lastChecked.fullText)
                }
                .padding(.horizontal, Theme.margin)
            }
            .scrollBounceBehavior(.basedOnSize)
            Button("Remove from list") {
                model.untrack(area)
                dismiss()
            }
            .fontWeight(.medium)
            .foregroundStyle(Theme.red)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.vertical, 12)
            .topLine()
        }
        .presentationDetents([.fraction(0.72), .large])
    }

    private func headline(stay: CurrentStay?, allowance: Allowance) -> String {
        if let stay {
            return stay.exceeded
                ? "Limit exceeded since \((stay.leaveBy + 1).fullText)"
                : "\(stay.left.dayText) left after today"
        }
        return "\(allowance.left.dayText) left"
    }

    private func line(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(Theme.mute).fixedSize()
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
                // One row, except at the very large accessibility text sizes.
                .lineLimit(textSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(0.75)
        }
        .padding(.vertical, 15)
        .topLine()
        .accessibilityElement(children: .combine)
    }
}
