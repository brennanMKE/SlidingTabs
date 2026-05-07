import SwiftUI

/// A drop-in chip view that approximates the Safari/Chrome tab look. Use it
/// as the `chip` closure body of `SlidingTabBar`, or build your own.
///
/// ```swift
/// SlidingTabBar(items: $tabs, activeID: $activeID) { tab, isActive in
///     DefaultTabChip(
///         title: tab.title,
///         systemImage: "doc.text",
///         isActive: isActive,
///         hasUnseen: tab.hasUnseen,
///         onClose: { close(tab.id) }
///     )
/// }
/// ```
public struct DefaultTabChip: View {

    private let title: String
    private let systemImage: String?
    private let isActive: Bool
    private let hasUnseen: Bool
    private let onClose: (() -> Void)?
    private let accent: Color
    private let inactiveBackground: Color
    private let inactiveBorder: Color
    private let textColor: Color
    private let mutedColor: Color

    @State private var isHovered: Bool = false

    /// Active tab never shows the dot, even if `hasUnseen` somehow lingers.
    private var showsUnseenDot: Bool { hasUnseen && !isActive }

    public init(
        title: String,
        systemImage: String? = nil,
        isActive: Bool,
        hasUnseen: Bool = false,
        onClose: (() -> Void)? = nil,
        accent: Color = .accentColor,
        inactiveBackground: Color = Color.gray.opacity(0.12),
        inactiveBorder: Color = Color.gray.opacity(0.25),
        textColor: Color = .primary,
        mutedColor: Color = .secondary
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isActive = isActive
        self.hasUnseen = hasUnseen
        self.onClose = onClose
        self.accent = accent
        self.inactiveBackground = inactiveBackground
        self.inactiveBorder = inactiveBorder
        self.textColor = textColor
        self.mutedColor = mutedColor
    }

    public var body: some View {
        HStack(spacing: 6) {
            // Reserve the dot slot so the chip width doesn't jump when the
            // indicator appears/disappears.
            ZStack {
                if showsUnseenDot {
                    Circle()
                        .fill(accent)
                        .frame(width: 6, height: 6)
                } else {
                    Color.clear.frame(width: 6, height: 6)
                }
            }

            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10))
                    .foregroundStyle(isActive ? accent : mutedColor)
            }

            Text(title)
                .font(.system(size: 12, weight: isActive ? .semibold : .regular))
                .foregroundStyle(textColor)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            // Reserve the close-button slot so the chip width doesn't jump
            // on hover. Hidden when not hovering and not active. Omitted
            // entirely if onClose is nil.
            if let onClose {
                ZStack {
                    if isHovered || isActive {
                        Button(action: onClose) {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(mutedColor)
                                .frame(width: 14, height: 14)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(width: 14, height: 14)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isActive ? accent.opacity(0.15) : inactiveBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(isActive ? accent : inactiveBorder, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

#if DEBUG
private struct PreviewTab: Identifiable {
    let id: UUID = UUID()
    var title: String
    var hasUnseen: Bool = false
}

#Preview("SlidingTabBar — light & dark") {
    @Previewable @State var tabs: [PreviewTab] = [
        PreviewTab(title: "Inbox"),
        PreviewTab(title: "Drafts", hasUnseen: true),
        PreviewTab(title: "Sent"),
        PreviewTab(title: "Archive")
    ]
    @Previewable @State var activeID: PreviewTab.ID? = nil

    VStack(spacing: 0) {
        SlidingTabBar(
            items: $tabs,
            activeID: $activeID,
            onAdd: { tabs.append(PreviewTab(title: "New")) }
        ) { tab, isActive in
            DefaultTabChip(
                title: tab.title,
                systemImage: "folder.fill",
                isActive: isActive,
                hasUnseen: tab.hasUnseen,
                onClose: { tabs.removeAll { $0.id == tab.id } }
            )
        }
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.95))
        .environment(\.colorScheme, .light)

        SlidingTabBar(
            items: $tabs,
            activeID: $activeID,
            onAdd: { tabs.append(PreviewTab(title: "New")) }
        ) { tab, isActive in
            DefaultTabChip(
                title: tab.title,
                systemImage: "folder.fill",
                isActive: isActive,
                hasUnseen: tab.hasUnseen,
                onClose: { tabs.removeAll { $0.id == tab.id } }
            )
        }
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.15))
        .environment(\.colorScheme, .dark)
    }
    .onAppear { activeID = tabs.first?.id }
}
#endif
