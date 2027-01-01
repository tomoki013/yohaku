import SwiftUI

/// Moving between periods — a day, a week, a month — works the same on every
/// tab: a pair of chevrons, a horizontal swipe, and a slide in that direction.
struct PeriodSelector<Title: View>: View {
    let previousLabel: LocalizedStringKey
    let nextLabel: LocalizedStringKey
    let onShift: (Int) -> Void
    @ViewBuilder let title: Title

    var body: some View {
        HStack(spacing: 16) {
            button("chevron.backward", label: previousLabel, value: -1)
            title
                .frame(maxWidth: .infinity)
            button("chevron.forward", label: nextLabel, value: 1)
        }
    }

    private func button(_ systemName: String, label: LocalizedStringKey, value: Int) -> some View {
        Button {
            onShift(value)
        } label: {
            Image(systemName: systemName)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(Text(label))
    }
}

enum PeriodSwipe {
    static let minimumDistance: CGFloat = 40

    /// +1 for the next period, -1 for the previous one, nil when the drag was
    /// not a deliberate horizontal swipe. Pages advance toward the leading
    /// edge, so the direction is mirrored in right-to-left languages.
    static func shift(for translation: CGSize, layoutDirection: LayoutDirection) -> Int? {
        guard abs(translation.width) > abs(translation.height),
              abs(translation.width) > minimumDistance else { return nil }
        let movesTowardLeading = (translation.width < 0) == (layoutDirection == .leftToRight)
        return movesTowardLeading ? 1 : -1
    }
}

private struct PeriodSwipeModifier: ViewModifier {
    @Environment(\.layoutDirection) private var layoutDirection

    let excludedFrame: CGRect?
    let onShift: (Int) -> Void

    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 30, coordinateSpace: .global)
                .onEnded { value in
                    if let excludedFrame, excludedFrame.contains(value.startLocation) { return }
                    guard let shift = PeriodSwipe.shift(
                        for: value.translation,
                        layoutDirection: layoutDirection
                    ) else { return }
                    onShift(shift)
                }
        )
    }
}

extension View {
    /// - Parameter excludedFrame: An area, in global coordinates, that handles
    ///   its own horizontal drags. A swipe starting there does not turn the page.
    func onPeriodSwipe(
        excluding excludedFrame: CGRect? = nil,
        perform onShift: @escaping (Int) -> Void
    ) -> some View {
        modifier(PeriodSwipeModifier(excludedFrame: excludedFrame, onShift: onShift))
    }
}

extension AnyTransition {
    static func period(direction: Int) -> AnyTransition {
        .asymmetric(
            insertion: .move(edge: direction > 0 ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: direction > 0 ? .leading : .trailing).combined(with: .opacity)
        )
    }
}
