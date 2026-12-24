import SwiftUI
import VisaDaysCore

struct TripsView: View {
    let open: (RootView.Sheet) -> Void

    @Environment(AppModel.self) private var model

    var body: some View {
        let ledger = model.ledger
        let trips = ledger.upcoming

        List {
            Text("Trips")
                .font(.system(size: 40))
                .tracking(-1.6)
                .padding(.top, 28)
                .padding(.bottom, 24)
                .accessibilityAddTraits(.isHeader)
                .plainRow()

            ForEach(trips) { trip in
                Button { open(.trip(TripForm(trip, kind: .future))) } label: {
                    TripRow(trip: trip, area: model.list.area(id: trip.areaID), check: ledger.check(TripDraft(trip)))
                }
                .buttonStyle(.plain)
                .plainRow()
                .swipeActions {
                    Button("Remove", role: .destructive) { model.deleteFuture(trip.id) }
                        .tint(Theme.remove)
                }
            }

            if trips.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("No trips yet").font(.title2)
                    Text("Plan a trip and see if it fits your visa-free days.")
                        .foregroundStyle(Theme.mute)
                        .padding(.bottom, 14)
                    Button("Add trip") { open(.trip(TripForm(kind: .future))) }
                        .buttonStyle(MainButtonStyle())
                }
                .plainRow()

                if model.data.past.isEmpty {
                    PastTripsCard(
                        title: "Travelled recently?",
                        text: "Add your recent trips first, so the limits are correct. If you have none, skip this and start planning.",
                        trips: [],
                        open: open
                    )
                }
            }
        }
        .plainList()
    }
}

private struct TripRow: View {
    let trip: Trip
    let area: VisaArea?
    let check: TripCheck?

    var body: some View {
        let isOver = (check?.over ?? 0) > 0
        let quiet = isOver ? Theme.red : Theme.mute

        HStack(spacing: 14) {
            if let area { Flag(code: area.flagCode) }
            VStack(alignment: .leading, spacing: 1) {
                PlaceName(name: area?.name ?? "Country no longer in the list", town: trip.town, isRed: isOver)
                Text(trip.datesText).font(.footnote).foregroundStyle(quiet)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 0) {
                if let check {
                    Text("\(check.length)").font(.system(size: 28)).foregroundStyle(isOver ? Theme.red : Theme.ink)
                        + Text(" / \(check.allowed)").font(.body).foregroundStyle(quiet)
                    Text(isOver ? "\(check.over.dayText) over" : "\(check.left) left")
                        .font(.footnote).foregroundStyle(quiet)
                } else {
                    Text("\(trip.length)").font(.system(size: 28))
                    Text("Not checked").font(.footnote).foregroundStyle(quiet)
                }
            }
            .fixedSize()
        }
        .monospacedDigit()
        .padding(.vertical, 20)
        .topLine()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
