import SwiftUI
import VisaDaysCore

/// A round flag, cut from the flag emoji so that every country has one.
struct Flag: View {
    let code: String
    var size: CGFloat = 32

    private var emoji: String {
        String(String.UnicodeScalarView(code.unicodeScalars.compactMap { Unicode.Scalar(0x1F1E6 + $0.value - 65) }))
    }

    var body: some View {
        Text(emoji)
            // The smallest size at which the emoji covers the whole circle.
            .font(.system(size: size * 1.9))
            .fixedSize()
            .frame(width: size, height: size)
            // Completes the circle for Nepal, whose flag is not a rectangle.
            .background(Theme.fill)
            .clipShape(.circle)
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

struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Theme.fill, in: .capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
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

/// A country and an optional town. The town is cut first when there is no room.
struct PlaceName: View {
    let name: String
    let town: String
    var isRed = false

    var body: some View {
        Group {
            if town.isEmpty {
                Text(name).fontWeight(.medium)
            } else {
                Text(name).fontWeight(.medium) + Text(" \(town)").foregroundStyle(isRed ? Theme.red : Theme.mute)
            }
        }
        .foregroundStyle(isRed ? Theme.red : Theme.ink)
        .lineLimit(2)
        .multilineTextAlignment(.leading)
    }
}

extension View {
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
