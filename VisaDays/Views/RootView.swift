import SwiftUI
import VisaDaysCore

/// The two screens, the bar that switches between them, and everything shown above them.
struct RootView: View {
    enum Tab: String, CaseIterable {
        case countries = "Countries"
        case trips = "Trips"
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
    @State private var tab = Tab.countries
    @State private var sheet: Sheet?

    var body: some View {
        Group {
            switch tab {
            case .countries: CountriesView(open: open)
            case .trips: TripsView(open: open)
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
                .foregroundStyle(Theme.background)
                .padding(.leading, 20)
                .padding(.trailing, 14)
                .frame(minHeight: 52)
                .background(Theme.ink, in: .rect(cornerRadius: 26))
                .transition(.opacity)
            }
            HStack {
                HStack(spacing: 0) {
                    ForEach(Tab.allCases, id: \.self) { item in
                        Button {
                            model.dismissNotice()
                            tab = item
                        } label: {
                            Text(item.rawValue)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(tab == item ? Theme.ink : Theme.mute)
                                .padding(.horizontal, 18)
                                .frame(height: 48)
                                .background(tab == item ? Theme.selectedTab : .clear, in: .capsule)
                        }
                        .accessibilityAddTraits(tab == item ? .isSelected : [])
                    }
                }
                .padding(4)
                .background(Theme.tabBar, in: .capsule)
                Spacer()
                Button {
                    open(tab == .countries ? .addCountries : .trip(TripForm(kind: .future)))
                } label: {
                    Image(systemName: "plus")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(Theme.background)
                        .frame(width: 56, height: 56)
                        .background(Theme.ink, in: .circle)
                }
                .accessibilityLabel(tab == .countries ? "Add country" : "Add trip")
            }
        }
        .padding(.horizontal, Theme.margin)
        .padding(.top, 28)
        .padding(.bottom, 8)
        .background {
            LinearGradient(
                stops: [.init(color: Theme.background.opacity(0), location: 0), .init(color: Theme.background, location: 0.5)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .animation(.default, value: model.notice?.id)
    }
}
