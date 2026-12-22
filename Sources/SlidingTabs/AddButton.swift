import SwiftUI

struct AddButton: View {
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 11 * textScale, weight: .semibold))
                .frame(width: 22 * textScale, height: 22 * textScale)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("New tab")
    }
}
