import SwiftUI
import VisaDaysCore

/// The searchable list of all areas.
struct AreaPicker: View {
    let isSelected: (VisaArea) -> Bool
    let select: (VisaArea) -> Void

    @Environment(AppModel.self) private var model
    @State private var search = ""

    private var matches: [VisaArea] {
        let text = search.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return model.list.areas }
        return model.list.areas.filter { area in
            area.name.localizedStandardContains(text)
                // Finds Schengen when the user types "Germany".
                || area.countryCodes.contains { CountryName.text($0).localizedStandardContains(text) }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search", text: $search, prompt: Text("Search").foregroundStyle(Theme.mute))
                .autocorrectionDisabled()
                .submitLabel(.done)
                .padding(.horizontal, 20)
                .frame(minHeight: 48)
                .background(Theme.fill, in: .capsule)
                .padding(.horizontal, Theme.margin)
                .padding(.top, 4)
                .padding(.bottom, 12)
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(matches) { area in
                        Button { select(area) } label: { row(area) }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isSelected(area) ? .isSelected : [])
                    }
                    if matches.isEmpty {
                        Text("Nothing found.")
                            .foregroundStyle(Theme.mute)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 24)
                    }
                    Text("Not every country is here. This is a selection for digital nomads, focused on places that are easy to combine on a long trip in Europe, the Middle East, Asia and the Americas. It is based on general feedback from travellers and is not a safety guarantee.")
                        .font(.footnote)
                        .foregroundStyle(Theme.mute)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 20)
                }
                .padding(.horizontal, Theme.margin)
                .padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.immediately)
            // Starts every search at the top. Otherwise the page can stay blank after scrolling down.
            .id(search)
        }
    }

    private func row(_ area: VisaArea) -> some View {
        HStack(spacing: 14) {
            Flag(code: area.flagCode)
            VStack(alignment: .leading, spacing: 1) {
                Text(area.name).fontWeight(.medium).multilineTextAlignment(.leading)
                Text(area.ruleText).font(.footnote).foregroundStyle(Theme.mute)
            }
            Spacer()
            Image(systemName: isSelected(area) ? "checkmark.circle.fill" : "circle")
                .font(.title2.weight(.light))
                .foregroundStyle(isSelected(area) ? Theme.ink : Theme.raised)
        }
        .padding(.vertical, 10)
        .frame(minHeight: 64)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
        .contentShape(.rect)
    }
}

struct AddCountriesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(close: { dismiss() }) { Text("Add countries") }
            AreaPicker(isSelected: { model.isTracked($0.id) }, select: { model.toggleTracking($0.id) })
        }
        .onDisappear { model.requestNotificationsIfUseful() }
    }
}
