import SwiftUI
import VisaDaysCore

struct DaysLeftView: View {
    /// Apple requires a link to the privacy policy inside the app.
    private static let privacyPolicy = URL(string: "https://zhenyad.github.io/visa-days-ios/privacy.html")!

    let open: (RootView.Sheet) -> Void
    let showPastTrips: () -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        let ledger = model.ledger
        let current = ledger.currentArea
        let others = model.data.tracked.compactMap { model.list.area(id: $0) }.filter { $0.id != current?.id }

        List {
            // The hyphen in "visa-free" does not break, so the word stays on one row.
            PageTitle("Days left", text: "Tap + to add a country and see how many visa\u{2011}free days you have left there.")

            Group {
                if model.locationAccess != .on { locationNotice }
                PastTripsHint(showPastTrips: showPastTrips)

                if let presence = model.data.presence {
                    if let current, let stay = ledger.currentStay, model.isTracked(current.id) {
                        Button { open(.area(current)) } label: {
                            CurrentAreaView(area: current, stay: stay, place: placeLabel)
                        }
                        .buttonStyle(.plain)
                    } else {
                        uncounted(area: current, countryCode: presence.countryCode)
                    }
                }

                if model.data.tracked.isEmpty {
                    emptyState
                } else if others.isEmpty {
                    Text("Add countries to see your days there.")
                        .foregroundStyle(Theme.mute)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 24)
                        .topLine()
                }
            }
            .plainRow()

            ForEach(others) { area in
                Button { open(.area(area)) } label: {
                    AreaRow(area: area, allowance: ledger.allowance(in: area))
                }
                .buttonStyle(.plain)
                .plainRow()
                .swipeActions {
                    Button("Remove", role: .destructive) { model.untrack(area) }
                        .tint(Theme.remove)
                }
            }

            VStack(alignment: .leading, spacing: 0) {
                Text("Visa-free days for the Ukrainian passport only.\nRules checked \(model.list.lastUpdated.fullText).")
                Link(destination: Self.privacyPolicy) {
                    Text("Privacy policy")
                        .underline()
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
            }
            .font(.footnote)
            .foregroundStyle(Theme.mute)
            .padding(.top, 24)
            .padding(.bottom, 12)
            .plainRow()
        }
        .plainList()
    }

    private var placeLabel: String {
        model.locationAccess == .on ? "You are here" : "Last known"
    }

    private var locationNotice: some View {
        Button {
            if model.locationAccess == .notAsked {
                model.requestLocation()
            } else if let url = URL(string: UIApplication.openSettingsURLString) {
                openURL(url)
            }
        } label: {
            HStack(spacing: 12) {
                Text("Turn on location for automatic counting")
                    .multilineTextAlignment(.leading)
                Spacer()
                Text("Turn on").fontWeight(.medium).fixedSize()
            }
            .font(.subheadline)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 52)
            .background(Theme.card, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .padding(.bottom, 20)
    }

    /// The user is in a country whose days are not shown: not in the list, or not tracked.
    private func uncounted(area: VisaArea?, countryCode: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            PlaceHeader(flagCode: area?.flagCode ?? countryCode, name: area?.name ?? CountryName.text(countryCode), label: placeLabel)
            Text(area == nil
                ? "No confirmed visa-free limit for this country. Check the official rules."
                : "Not on your list, so days are not shown.")
                .foregroundStyle(Theme.mute)
            if let area {
                Button("Track \(area.name)") {
                    model.track(area.id)
                    model.requestNotificationsIfUseful()
                }
                .buttonStyle(MainButtonStyle())
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 26)
        .topLine()
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("No countries yet").font(.title2)
            Button("Add countries") { open(.addCountries) }
                .buttonStyle(MainButtonStyle())
        }
        .padding(.bottom, 8)
    }
}

private struct PlaceHeader: View {
    let flagCode: String
    let name: String
    let label: String

    var body: some View {
        HStack(spacing: 12) {
            Flag(code: flagCode)
            Text(name)
                .font(.title3.weight(.medium))
                .multilineTextAlignment(.leading)
            Spacer()
            Text(label)
                .font(.footnote)
                .foregroundStyle(Theme.mute)
                .fixedSize()
        }
    }
}

private struct CurrentAreaView: View {
    let area: VisaArea
    let stay: CurrentStay
    let place: String

    var body: some View {
        let alert: Color? = stay.left <= 7 ? Theme.red : nil

        VStack(alignment: .leading, spacing: 0) {
            PlaceHeader(flagCode: area.flagCode, name: area.name, label: place)
            HStack(alignment: .lastTextBaseline, spacing: 12) {
                Text("\(stay.left)")
                    .font(.system(size: 112, weight: .light))
                    .tracking(-6)
                    .foregroundStyle(alert ?? Theme.ink)
                VStack(alignment: .leading, spacing: 0) {
                    Text(stay.left == 1 ? "day left" : "days left")
                    if stay.exceeded { Text("Limit exceeded") }
                }
                .font(.title3)
                .foregroundStyle(stay.exceeded ? Theme.red : Theme.mute)
            }
            .padding(.bottom, 6)
            DaysBar(left: stay.left, allowed: area.daysAllowed, height: 10)
            HStack(alignment: .top) {
                fact("Must leave by", stay.leaveBy.fullText, .leading)
                Spacer()
                fact("Days used", "\(stay.used) of \(area.daysAllowed)", .trailing)
            }
            .padding(.top, 18)
        }
        .padding(.top, 20)
        .padding(.bottom, 26)
        .topLine()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func fact(_ label: String, _ value: String, _ alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(label).font(.footnote).foregroundStyle(Theme.mute)
            Text(value).fontWeight(.medium)
        }
    }
}

private struct AreaRow: View {
    let area: VisaArea
    let allowance: Allowance

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Flag(code: area.flagCode).padding(.top, 4)
            VStack(spacing: 10) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(area.name).fontWeight(.medium).multilineTextAlignment(.leading)
                        Text("\(allowance.used) of \(area.daysAllowed) days used")
                            .font(.footnote).foregroundStyle(Theme.mute)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(allowance.left)").font(.system(size: 28)).tracking(-0.8)
                        Text(allowance.left == 1 ? "day left" : "days left")
                            .font(.footnote).foregroundStyle(Theme.mute)
                    }
                    .fixedSize()
                }
                DaysBar(left: allowance.left, allowed: area.daysAllowed)
            }
        }
        .monospacedDigit()
        .padding(.vertical, 14)
        .topLine()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
