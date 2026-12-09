import SwiftUI

/// One item of the "+" button's context menu.
public struct SlidingTabBarAddMenuItem: Identifiable {
    public let id: String
    public var title: String
    public var systemImage: String?
    public var isEnabled: Bool
    public var accessibilityIdentifier: String?
    public var action: () -> Void

    public init(
        id: String,
        title: String,
        systemImage: String? = nil,
        isEnabled: Bool = true,
        accessibilityIdentifier: String? = nil,
        action: @escaping () -> Void
    ) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.isEnabled = isEnabled
        self.accessibilityIdentifier = accessibilityIdentifier
        self.action = action
    }
}

struct AddButton: View {
    let action: () -> Void
    let menuItems: [SlidingTabBarAddMenuItem]

    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

    var body: some View {
        // No `.contextMenu` at all without items, so a right-click does
        // nothing, as before.
        if menuItems.isEmpty {
            button
        } else {
            button.contextMenu {
                ForEach(menuItems) { item in
                    Button {
                        item.action()
                    } label: {
                        if let systemImage = item.systemImage {
                            Label(item.title, systemImage: systemImage)
                        } else {
                            Text(item.title)
                        }
                    }
                    .disabled(!item.isEnabled)
                    .accessibilityIdentifier(item.accessibilityIdentifier ?? item.id)
                }
            }
        }
    }

    private var button: some View {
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
