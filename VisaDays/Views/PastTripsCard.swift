import SwiftUI
import VisaDaysCore

/// A card made of list rows, so that each trip has the standard swipe to remove.
struct PastTripsCard: View {
    let title: String
    let text: String
    let trips: [Trip]
    let open: (RootView.Sheet) -> Void

    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).fontWeight(.medium)
                Spacer()
                Text("Optional")
                    .font(.caption)
                    .foregroundStyle(Theme.mute)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .overlay { Capsule().stroke(Theme.fill) }
            }
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.mute)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 16)
        .background(Theme.card, in: UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24))
        .padding(.top, 36)
        .plainRow()

        ForEach(trips) { trip in
            Button { open(.trip(TripForm(trip, kind: .past))) } label: { row(trip) }
                .buttonStyle(.plain)
                .plainRow()
                .swipeActions {
                    Button("Remove", role: .destructive) { model.deletePast(trip.id) }
                        .tint(Theme.remove)
                }
        }

        Button("Add past trip") { open(.trip(TripForm(kind: .past))) }
            .buttonStyle(SoftButtonStyle())
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 20)
            .background(Theme.card, in: UnevenRoundedRectangle(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
            .plainRow()
    }

    private func row(_ trip: Trip) -> some View {
        let area = model.list.area(id: trip.areaID)
        return HStack(spacing: 14) {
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
        .padding(.vertical, 16)
        .topLine()
        .padding(.horizontal, 20)
        .background(Theme.card)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
