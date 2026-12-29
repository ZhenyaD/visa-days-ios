import SwiftUI

/// Points new users to the Past trips page. It goes away for good after the first past trip, or when closed.
struct PastTripsHint: View {
    static let closedKey = "pastTripsHintClosed"

    let showPastTrips: () -> Void

    @Environment(AppModel.self) private var model
    @AppStorage(closedKey) private var isClosed = false

    var body: some View {
        if !isClosed, model.data.past.isEmpty, !model.data.tracked.isEmpty {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Travelled recently?").fontWeight(.medium)
                    Text("Add past trips so your days left are correct.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.mute)
                    Button(action: showPastTrips) {
                        Text("Add past trips")
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 4)
                Spacer(minLength: 8)
                Button { isClosed = true } label: {
                    Image(systemName: "xmark")
                        .foregroundStyle(Theme.mute)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .accessibilityLabel("Close")
                .padding(.top, 4)
            }
            .buttonStyle(.plain)
            .padding(.leading, 16)
            .padding(.trailing, 4)
            .background(Theme.card, in: .rect(cornerRadius: 20))
            .padding(.bottom, 20)
        }
    }
}
