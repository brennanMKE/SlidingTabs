# SlidingTabs

A Safari-style horizontal tab bar for SwiftUI with drag-to-reorder. Bring your own data and chip view; SlidingTabs owns the drag mechanic.

![SlidingTabs demo](SlidingTabs.gif)

## Features

- Drag-to-reorder — the dragged chip floats above the bar while neighbors slide to open a gap where it will land. On iOS and iPadOS, press and hold a tab to start dragging.
- Scrolls horizontally when tabs do not fit, and keeps the active tab in view. Holding a dragged tab near an edge scrolls the bar.
- Supports VoiceOver (including reordering with "Move Left" and "Move Right" actions), Dynamic Type, Reduce Motion, and right-to-left layouts.
- Variable chip widths, measured per-chip via `onGeometryChange`.
- Safari-style swap threshold: a chip swaps the instant the cursor enters another chip's `[anchorX, anchorX + width)` range.
- Generic over your `Identifiable` item type. You own the array and the active selection.
- Optional `DefaultTabChip` drop-in with active highlight, close button, and unseen-changes dot — or supply your own chip view.
- Optional "+" add button.

## Requirements

- Swift 6.3+
- macOS 15, iOS 18, or iPadOS 18

## Installation

Swift Package Manager. Add to your `Package.swift`:

```swift
.package(url: "https://github.com/brennanMKE/SlidingTabs", from: "1.0.0")
```

Then depend on the `SlidingTabs` product from your target.

## Usage

```swift
import SwiftUI
import SlidingTabs

struct Tab: Identifiable {
    let id = UUID()
    var title: String
    var hasUnseen: Bool = false
}

struct ContentView: View {
    @State private var tabs: [Tab] = [
        Tab(title: "Inbox"),
        Tab(title: "Drafts", hasUnseen: true),
        Tab(title: "Sent"),
        Tab(title: "Archive")
    ]
    @State private var activeID: Tab.ID?

    var body: some View {
        SlidingTabBar(
            items: $tabs,
            activeID: $activeID,
            onReorderCommit: { /* persist new order */ },
            onAdd: { tabs.append(Tab(title: "New")) }
        ) { tab, isActive in
            DefaultTabChip(
                title: tab.title,
                systemImage: "folder.fill",
                isActive: isActive,
                hasUnseen: tab.hasUnseen,
                onClose: { close(tab.id) }
            )
        }
        .onAppear { activeID = tabs.first?.id }
    }

    /// Closes a tab, selecting a neighbor if it was the active one.
    private func close(_ id: Tab.ID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs.remove(at: index)
        if activeID == id {
            activeID = tabs.isEmpty ? nil : tabs[min(index, tabs.count - 1)].id
        }
    }
}
```

### Custom chips

`SlidingTabBar` is generic over the chip view. The `chip` closure receives the item and a `Bool` indicating whether it is the active tab:

```swift
SlidingTabBar(items: $tabs, activeID: $activeID) { tab, isActive in
    MyChip(tab: tab, isActive: isActive)
}
```

### Configuration

`SlidingTabBar` accepts these initializer parameters:

| Parameter | Default | Description |
| --- | --- | --- |
| `spacing` | `6` | Horizontal gap between chips. |
| `defaultItemWidth` | `200` | Fallback width for chips not yet measured. |
| `barHeight` | `36` | Bar height at the default text size; scales with Dynamic Type. |
| `horizontalPadding` | `12` | Leading/trailing padding inside the bar. |
| `verticalPadding` | `6` | Top/bottom padding inside the bar. |
| `onReorderCommit` | `nil` | Called once after a drop mutates the items array. |
| `onAdd` | `nil` | If non-nil, renders a "+" button after the chips. |

To give the "+" button a context menu, use the initializer that takes
`addMenuItems:`. An empty list, or no `onAdd`, means no context menu.

```swift
SlidingTabBar(
    items: $tabs,
    activeID: $activeID,
    onAdd: { tabs.append(Tab()) },
    addMenuItems: [
        SlidingTabBarAddMenuItem(id: "new", title: "New Tab") { tabs.append(Tab()) },
        SlidingTabBarAddMenuItem(id: "remote", title: "New Remote Tab", systemImage: "network") { openRemote() },
    ]
) { tab, isActive in
    TabChip(title: tab.title, isActive: isActive)
}
```

## How the drag works

The HStack does all layout for non-dragged chips — no per-chip `.offset(x:)` compensation. The dragged chip is a separate floating overlay that follows the cursor 1:1. Its own cell in the HStack becomes a transparent gap of the same width, which moves to the slot where the chip would land; SwiftUI animates the neighbors as the HStack reflows. The items array changes once, on drop. A cancelled drag changes nothing.

See `Sources/SlidingTabs/SlidingTabBar.swift` for the full doc comment.

## License

MIT
