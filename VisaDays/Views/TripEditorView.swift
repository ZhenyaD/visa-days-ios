import SwiftUI
import VisaDaysCore

/// Adds or edits a past or future trip.
struct TripEditorView: View {
    private enum End {
        case from, to
    }

    private enum Field {
        case town, visaDays
    }

    private static let townLimit = 40
    private static let visaDigits = 3

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var form: TripForm
    @State private var editedEnd = End.from
    @State private var month: CalendarMonth?
    @State private var isPicking = false
    @FocusState private var focus: Field?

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
                    if form.offersVisa(in: model.list) { visaFields }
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
                .focused($focus, equals: .town)
                .onChange(of: form.town) { _, town in
                    if town.count > Self.townLimit { form.town = String(town.prefix(Self.townLimit)) }
                }
        }
    }

    @ViewBuilder
    private var visaFields: some View {
        Toggle(isOn: $form.hasVisa) {
            Text("Electronic visa").font(.subheadline).foregroundStyle(Theme.mute)
        }
        .tint(Theme.green)
        .padding(.trailing, 2)
        .frame(minHeight: 54)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
        .onChange(of: form.hasVisa) { _, hasVisa in
            focus = hasVisa ? .visaDays : nil
        }
        if form.hasVisa {
            field("Days allowed") {
                TextField("Days allowed", text: $form.visaText, prompt: Text("For example, 60").foregroundStyle(Theme.mute))
                    .fontWeight(.medium)
                    .keyboardType(.numberPad)
                    .focused($focus, equals: .visaDays)
                    .onChange(of: form.visaText) { _, text in
                        // Also reads digits of other scripts.
                        let digits = text.compactMap(\.wholeNumberValue).filter { $0 < 10 }.map(String.init).joined()
                        form.visaText = String(digits.prefix(Self.visaDigits))
                    }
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
            focus = nil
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
        focus = nil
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
