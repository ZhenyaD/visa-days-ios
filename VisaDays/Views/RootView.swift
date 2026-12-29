import SwiftUI
import VisaDaysCore

/// The three pages, the bar that switches between them, and everything shown above them.
struct RootView: View {
    enum Tab: CaseIterable {
        case daysLeft, trips, pastTrips

        /// The bar shows icons only, so VoiceOver reads this.
        var title: String {
            switch self {
            case .daysLeft: "Days left"
            case .trips: "Trips"
            case .pastTrips: "Past trips"
            }
        }

        var icon: String {
            switch self {
            case .daysLeft: "globe"
            case .trips: "airplane"
            case .pastTrips: "clock.arrow.circlepath"
            }
        }

        var addLabel: String {
            switch self {
            case .daysLeft: "Add country"
            case .trips: "Add trip"
            case .pastTrips: "Add past trip"
            }
        }
    }

    enum Sheet: Identifiable {
        case addCountries
        case area(VisaArea)
        case trip(TripForm)

        var id: String {
            switch self {
            case .addCountries: "add"
            case .area(let area): area.id
            case .trip(let form): form.id.uuidString
            }
        }
    }

    @Environment(AppModel.self) private var model
    @State private var tab = Tab.daysLeft
    @State private var sheet: Sheet?
    @AppStorage(PastTripsHint.closedKey) private var isPastTripsHintClosed = false
    @Namespace private var selection

    var body: some View {
        Group {
            switch tab {
            case .daysLeft: DaysLeftView(open: open, showPastTrips: { tab = .pastTrips })
            case .trips: TripsView(open: open)
            case .pastTrips: PastTripsView(open: open)
            }
        }
        .foregroundStyle(Theme.ink)
        // Keeps rows from showing behind the clock and battery while scrolling.
        .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 0).background(Theme.background) }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .background(Theme.background)
        .sheet(item: $sheet) { sheet in
            Group {
                switch sheet {
                case .addCountries: AddCountriesView()
                case .area(let area): AreaDetailView(area: area)
                case .trip(let form): TripEditorView(form: form)
                }
            }
            .foregroundStyle(Theme.ink)
            .presentationBackground(Theme.card)
            .presentationCornerRadius(28)
        }
        // Deleting the only past trip later does not bring the card back.
        .onChange(of: model.data.past.isEmpty, initial: true) { _, isEmpty in
            if !isEmpty { isPastTripsHintClosed = true }
        }
        .task(id: model.notice?.id) {
            guard model.notice != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { model.dismissNotice() }
        }
    }

    private func open(_ sheet: Sheet) {
        model.dismissNotice()
        self.sheet = sheet
    }

    private var bottomBar: some View {
        VStack(spacing: 16) {
            if let notice = model.notice {
                HStack {
                    Text(notice.text)
                    Spacer()
                    Button("Undo") { model.undo() }
                        .fontWeight(.semibold)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .padding(.leading, 20)
                .padding(.trailing, 14)
                .frame(minHeight: 52)
                .background(Theme.raised, in: .rect(cornerRadius: 26))
                .transition(.opacity)
            }
            HStack(spacing: 8) {
                tabs
                Button(action: add) {
                    Image(systemName: "plus")
                        .font(.system(size: 23))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 60, height: 60)
                        .glass(in: Circle())
                        .contentShape(.circle)
                }
                .accessibilityLabel(tab.addLabel)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
        .padding(.bottom, 4)
        .background {
            LinearGradient(
                // Rows stay faintly visible behind the bar, so that the glass has something to show.
                stops: [
                    .init(color: Theme.background.opacity(0), location: 0),
                    .init(color: Theme.background.opacity(0.8), location: 0.65),
                    .init(color: Theme.background, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .animation(.default, value: model.notice?.id)
    }

    private var tabs: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { item in
                let isSelected = tab == item
                Button {
                    model.dismissNotice()
                    tab = item
                } label: {
                    Image(systemName: item.icon)
                        .font(.system(size: 22, weight: isSelected ? .medium : .regular))
                        .foregroundStyle(isSelected ? .white : Theme.tabIcon)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Theme.selectedTab)
                                    .strokeBorder(Theme.glassEdge, lineWidth: 1)
                                    .matchedGeometryEffect(id: "selected", in: selection)
                            }
                        }
                        .contentShape(.capsule)
                }
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityShowsLargeContentViewer { Label(item.title, systemImage: item.icon) }
            }
        }
        .padding(4)
        .glass(in: Capsule())
        .animation(.snappy(duration: 0.25), value: tab)
    }

    private func add() {
        switch tab {
        case .daysLeft: open(.addCountries)
        case .trips: open(.trip(TripForm(kind: .future)))
        case .pastTrips: open(.trip(TripForm(kind: .past)))
        }
    }
}
