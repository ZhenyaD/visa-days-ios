import SwiftUI
import VisaDaysCore

/// Adds or edits a past or future trip.
struct TripEditorView: View {
    private enum End {
        case from, to
    }

    private static let townLimit = 40

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var form: TripForm
    @State private var editedEnd = End.from
    @State private var month: CalendarMonth?
    @State private var isPicking = false
    @FocusState private var isTownFocused: Bool

    init(form: TripForm) {
        _form = State(initialValue: form)
    }

    var body: some View {
        if isPicking {
            VStack(spacing: 0) {
                SheetHeader(close: { isPicking = false }) { Text("Country") }
                AreaPicker(isSelected: { $0.id == form.areaID }) { area in
                    form.areaID = area.id
                    isPicking = false
                }
            }
        } else {
            editor
        }
    }

    private var title: String {
        (form.isNew ? "New " : "Edit ") + (form.kind == .past ? "past trip" : "trip")
    }

    private var editor: some View {
        let ledger = model.ledger
        let check = form.check(in: ledger)
        let verdict = TripVerdict(form: form, check: check, ledger: ledger)

        return VStack(spacing: 0) {
            SheetHeader(close: { dismiss() }) { Text(title) }
            ScrollView {
                VStack(spacing: 0) {
                    countryField
                    townField
                    HStack(spacing: 8) {
                        dateBox("From", form.from, .from)
                        dateBox("To", form.to, .to)
                    }
                    .padding(.top, 16)
                    .padding(.bottom, 8)
                    MonthCalendar(
                        month: Binding(get: { month ?? CalendarMonth(form.from ?? model.today) }, set: { month = $0 }),
                        form: form, check: check, ledger: ledger, select: select
                    )
                    if !form.isNew {
                        Button("Delete trip") {
                            form.kind == .past ? model.deletePast(form.id) : model.deleteFuture(form.id)
                            dismiss()
                        }
                        .fontWeight(.medium)
                        .foregroundStyle(Theme.red)
                        .frame(maxWidth: .infinity, minHeight: 48)
                    }
                }
                .padding(.horizontal, Theme.margin)
                .padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.immediately)
            footer(verdict)
        }
    }

    private var countryField: some View {
        Button { isPicking = true } label: {
            field("Country") {
                if let area = form.areaID.flatMap({ model.list.area(id: $0) }) {
                    Flag(code: area.flagCode, size: 22)
                    Text(area.name).fontWeight(.medium).multilineTextAlignment(.leading)
                } else {
                    Text("Select").foregroundStyle(Theme.mute)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var townField: some View {
        field("Town") {
            TextField("Town", text: $form.town, prompt: Text("Optional").foregroundStyle(Theme.mute))
                .fontWeight(.medium)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isTownFocused)
                .onChange(of: form.town) { _, town in
                    if town.count > Self.townLimit { form.town = String(town.prefix(Self.townLimit)) }
                }
        }
    }

    private func field(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Theme.mute)
                .frame(minWidth: 76, alignment: .leading)
            content()
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .frame(minHeight: 54)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
        .contentShape(.rect)
    }

    private func dateBox(_ label: String, _ day: Day?, _ end: End) -> some View {
        Button {
            isTownFocused = false
            editedEnd = end
            if let day { month = CalendarMonth(day) }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.footnote).foregroundStyle(Theme.mute)
                Text(day?.fullText ?? "Select").fontWeight(.medium)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Theme.tabBar, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).stroke(editedEnd == end ? Theme.ink : .clear) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(editedEnd == end ? .isSelected : [])
    }

    private func select(_ day: Day) {
        isTownFocused = false
        // Stay on the visible month after the first tap.
        month = CalendarMonth(day)
        if editedEnd == .to, let from = form.from, day >= from {
            form.to = day
        } else {
            form.from = day
            if let to = form.to, to < day { form.to = nil }
            editedEnd = .to
        }
    }

    private func footer(_ verdict: TripVerdict) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verdict.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(verdict.isProblem ? Theme.red : Theme.ink)
                if let detail = verdict.detail {
                    Text(detail).font(.footnote).foregroundStyle(Theme.mute)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            Button(verdict.shift == nil ? "Save" : "Save and shift later trips") { save(verdict) }
                .buttonStyle(MainButtonStyle())
                .disabled(!verdict.canSave)
        }
        .padding(.horizontal, Theme.margin)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .topLine()
    }

    private func save(_ verdict: TripVerdict) {
        guard verdict.canSave, let trip = form.trip else { return }
        if form.kind == .past {
            model.savePast(trip)
        } else {
            model.saveFuture(trip, shifting: verdict.shift)
        }
        dismiss()
    }
}
