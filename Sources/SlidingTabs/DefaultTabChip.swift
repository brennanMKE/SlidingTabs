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
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

    /// Touch has no hover, so the close button is always visible on iOS.
    private var showsCloseButton: Bool {
        #if os(iOS)
        true
        #else
        isHovered || isActive
        #endif
    }

    /// Extra touch area around the close button.
    private var closeButtonOutset: CGFloat {
        #if os(iOS)
        8
        #else
        0
        #endif
    }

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
                        .frame(width: 6 * textScale, height: 6 * textScale)
                } else {
                    Color.clear.frame(width: 6 * textScale, height: 6 * textScale)
                }
            }

            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10 * textScale))
                    .foregroundStyle(isActive ? accent : mutedColor)
            }

            Text(title)
                .font(.system(size: 12 * textScale, weight: isActive ? .semibold : .regular))
                .foregroundStyle(textColor)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            // Reserve the close-button slot so the chip width doesn't jump
            // on hover. Omitted entirely if onClose is nil.
            if let onClose {
                ZStack {
                    if showsCloseButton {
                        Button(action: onClose) {
                            Image(systemName: "xmark")
                                .font(.system(size: 9 * textScale, weight: .bold))
                                .foregroundStyle(mutedColor)
                                .frame(width: 14 * textScale, height: 14 * textScale)
                                .contentShape(Rectangle().inset(by: -closeButtonOutset))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(width: 14 * textScale, height: 14 * textScale)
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
        // One element per tab; closing is an action, so it does not depend on
        // the close button being visible.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(showsUnseenDot ? Text("Unseen changes") : Text(verbatim: ""))
        .accessibilityActions {
            if let onClose {
                Button("Close Tab", action: onClose)
            }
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

    func close(_ id: PreviewTab.ID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs.remove(at: index)
        if activeID == id {
            activeID = tabs.isEmpty ? nil : tabs[min(index, tabs.count - 1)].id
        }
    }

    return     VStack(spacing: 0) {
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
                onClose: { close(tab.id) }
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
                onClose: { close(tab.id) }
            )
        }
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.15))
        .environment(\.colorScheme, .dark)
    }
    .onAppear { activeID = tabs.first?.id }
}
#endif
