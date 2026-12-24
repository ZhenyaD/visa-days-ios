import SwiftUI
import VisaDaysCore

/// A round flag. The artwork is drawn for circles, so nothing is cut off or stretched.
struct Flag: View {
    /// ISO country code, or "EU" for the Schengen Area.
    let code: String
    var size: CGFloat = 32

    var body: some View {
        Image("Flags/\(code)")
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Shows days left: full at the maximum, empty at 0.
struct DaysBar: View {
    let left: Int
    let allowed: Int
    var height: CGFloat = 3

    var body: some View {
        GeometryReader { space in
            Capsule()
                .fill(Theme.status(daysLeft: left))
                .frame(width: space.size.width * min(1, Double(left) / Double(allowed)))
        }
        .frame(height: height)
        .background(Theme.fill, in: .capsule)
        .clipShape(.capsule)
        .accessibilityHidden(true)
    }
}

/// The main button of a screen.
struct MainButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(isEnabled ? Theme.background : Theme.mute)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(isEnabled ? Theme.ink : Theme.fill, in: .capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// The title at the top of a page, with an optional short text under it.
struct PageTitle: View {
    let title: String
    let text: String?

    init(_ title: String, text: String? = nil) {
        self.title = title
        self.text = text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 40))
                .tracking(-1.6)
                .accessibilityAddTraits(.isHeader)
            if let text {
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 22)
        .plainRow()
    }
}

struct SheetHeader<Title: View>: View {
    let close: () -> Void
    @ViewBuilder let title: Title

    var body: some View {
        HStack(spacing: 12) {
            title
                .font(.title3.weight(.medium))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(action: close) {
                Image(systemName: "xmark")
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.mute)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Close")
            .padding(.trailing, -10)
        }
        .padding(.horizontal, Theme.margin)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

/// A country with the optional town on its own row. A long town is cut, the country is not.
struct PlaceName: View {
    let name: String
    let town: String
    var isRed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name)
                .fontWeight(.medium)
                .foregroundStyle(isRed ? Theme.red : Theme.ink)
                .multilineTextAlignment(.leading)
            if !town.isEmpty {
                Text(town)
                    .foregroundStyle(isRed ? Theme.red : Theme.mute)
                    .lineLimit(1)
            }
        }
    }
}

extension View {
    /// Dark glass. Before iOS 26 the system has none, so blur, a dark tint and a light edge stand in for it.
    @ViewBuilder
    func glass(in shape: some InsettableShape) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.tint(Theme.glass.opacity(0.6)), in: shape)
        } else {
            background {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay { shape.fill(Theme.glass.opacity(0.7)) }
                    .overlay { shape.strokeBorder(Theme.glassEdge, lineWidth: 1) }
                    .shadow(color: .black.opacity(0.5), radius: 12, y: 8)
            }
        }
    }

    /// Removes the standard list look, because the design draws its own rows.
    func plainRow(background: Color = Theme.background) -> some View {
        listRowInsets(EdgeInsets(top: 0, leading: Theme.margin, bottom: 0, trailing: Theme.margin))
            .listRowSeparator(.hidden)
            .listRowBackground(background)
    }

    func plainList() -> some View {
        listStyle(.plain)
            .environment(\.defaultMinListRowHeight, 0)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
    }

    func topLine() -> some View {
        overlay(alignment: .top) { Theme.line.frame(height: 1) }
    }
}
