import SwiftUI
import VisaDaysCore

struct PastTripsView: View {
    let open: (RootView.Sheet) -> Void

    @Environment(AppModel.self) private var model

    var body: some View {
        let trips = model.data.past.sorted { $0.from > $1.from }

        List {
            PageTitle(
                "Past trips",
                text: "Add recent trips once, including days already spent where you are now. After that, the app counts on its own while location is on."
            )

            ForEach(trips) { trip in
                Button { open(.trip(TripForm(trip, kind: .past))) } label: {
                    PastTripRow(trip: trip, area: model.list.area(id: trip.areaID))
                }
                .buttonStyle(.plain)
                .plainRow()
                .swipeActions {
                    Button("Remove", role: .destructive) { model.deletePast(trip.id) }
                        .tint(Theme.remove)
                }
            }

            if trips.isEmpty {
                Button("Add past trip") { open(.trip(TripForm(kind: .past))) }
                    .buttonStyle(MainButtonStyle())
                    .plainRow()
            }
        }
        .plainList()
    }
}

private struct PastTripRow: View {
    let trip: Trip
    let area: VisaArea?

    var body: some View {
        HStack(spacing: 14) {
            if let area { Flag(code: area.flagCode) }
            VStack(alignment: .leading, spacing: 1) {
                PlaceName(name: area?.name ?? "Country no longer in the list", town: trip.town)
                Text(trip.datesText).font(.footnote).foregroundStyle(Theme.mute)
            }
            // Leaves enough room for dates in two years on one row.
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(trip.length.dayText).font(.footnote).foregroundStyle(Theme.mute).fixedSize()
        }
        .monospacedDigit()
        .padding(.vertical, 18)
        .topLine()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
