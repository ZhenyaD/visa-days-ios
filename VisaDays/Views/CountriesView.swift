import SwiftUI
import VisaDaysCore

struct CountriesView: View {
    let open: (RootView.Sheet) -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        let ledger = model.ledger
        let current = ledger.currentArea
        let others = model.data.tracked.compactMap { model.list.area(id: $0) }.filter { $0.id != current?.id }

        List {
            Group {
                if model.locationAccess != .on { locationNotice }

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

            PastTripsCard(
                title: "Past trips",
                text: "Only needed if you travelled recently or already spent days in the country you are in. Add those trips once, so the days left are correct. After that, the app counts on its own while location is on.",
                trips: model.data.past.sorted { $0.from > $1.from },
                open: open
            )

            Text("Visa-free days for the Ukrainian passport only.\nRules checked \(model.list.lastUpdated.fullText).")
                .font(.footnote)
                .foregroundStyle(Theme.mute)
                .padding(.vertical, 24)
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
        .padding(.top, 12)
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
        .padding(.vertical, 28)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("No countries yet")
                .font(.system(size: 32))
                .tracking(-0.9)
            Text("Add the countries you want to track and see how many visa-free days you have in each.")
                .foregroundStyle(Theme.mute)
                .padding(.bottom, 14)
            Button("Add countries") { open(.addCountries) }
                .buttonStyle(MainButtonStyle())
        }
        .padding(.top, 44)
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
                    .monospacedDigit()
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
        .padding(.top, 28)
        .padding(.bottom, 32)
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
