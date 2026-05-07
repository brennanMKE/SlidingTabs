# SlidingTabs

A Safari-style horizontal tab bar for SwiftUI with drag-to-reorder. Bring your own data and chip view; SlidingTabs owns the drag mechanic.

![SlidingTabs demo](SlidingTabs.gif)

## Features

- Drag-to-reorder with a phantom-slot, ghost + placeholder layout — the dragged chip floats above the bar while neighbors slide naturally into the wake.
- Variable chip widths, measured per-chip via `onGeometryChange`.
- Safari-style swap threshold: a chip swaps the instant the cursor enters another chip's `[anchorX, anchorX + width)` range.
- Generic over your `Identifiable` item type. You own the array and the active selection.
- Optional `DefaultTabChip` drop-in with active highlight, close button, and unseen-changes dot — or supply your own chip view.
- Optional "+" add button.

## Requirements

- Swift 6.3+
- iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2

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
                onClose: { tabs.removeAll { $0.id == tab.id } }
            )
        }
        .onAppear { activeID = tabs.first?.id }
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
| `barHeight` | `36` | Pinned bar height. |
| `horizontalPadding` | `12` | Leading/trailing padding inside the bar. |
| `verticalPadding` | `6` | Top/bottom padding inside the bar. |
| `onReorderCommit` | `nil` | Called once after a drop mutates the items array. |
| `onAdd` | `nil` | If non-nil, renders a "+" button after the chips. |

## How the drag works

The HStack does all layout for non-dragged chips — no per-chip `.offset(x:)` compensation. The dragged chip is a separate floating overlay that follows the cursor 1:1. At its original index sits a ghost cell (transparent) whose width animates between the chip's measured width and `0`; at the phantom slot index sits a transparent placeholder of the dragged chip's width. SwiftUI animates the HStack reflow as the placeholder moves and the ghost shrinks/grows.

See `Sources/SlidingTabs/SlidingTabBar.swift` for the full doc comment.

## License

MIT
