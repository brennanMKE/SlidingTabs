# Changelog

All notable changes to SlidingTabs are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `SlidingTabBarAddMenuItem` and a `SlidingTabBar` initializer with `addMenuItems:`, which gives the "+" button a context menu. The existing initializer is unchanged and shows no context menu.

## [1.0.2] - 2026-12-21

### Added

- Holding a dragged tab near either edge scrolls the bar, so a tab can be moved anywhere in an overflowing row in one drag.

## [1.0.1] - 2026-12-21

### Added

- Tabs scroll horizontally when they do not fit, and the active tab scrolls into view.
- VoiceOver support: each tab reports its title, selected state and unseen changes, with "Close Tab", "Move Left" and "Move Right" actions.
- Text, icons and the bar height scale with Dynamic Type.
- Reduce Motion is respected while dragging.

### Changed

- On iOS and iPadOS, press and hold a tab to start dragging it. A swipe now scrolls the bar.
- `DefaultTabChip` always shows its close button on iOS and iPadOS, with a larger touch area.

### Fixed

- Crash, or the wrong tab moving, when tabs were removed during a drag.
- A cancelled drag left the tab floating.
- Dragging picked up and dropped the wrong tab in right-to-left layouts.
- Neighboring tabs shifted by the spacing amount during a drag.

### Removed

- tvOS, watchOS and visionOS from the supported platforms. The package never compiled for tvOS or watchOS.

## [1.0.0] - 2026-08-06

### Added

- `SlidingTabBar<Item, Chip>` — Safari-style horizontal tab bar with drag-to-reorder, generic over your `Identifiable` item and chip view.
- `DefaultTabChip` — drop-in chip with active highlight, optional close button, and unseen-changes dot.
- Phantom-slot, ghost + placeholder reorder mechanic with per-chip width measurement via `onGeometryChange`.
- Optional `onAdd` "+" button and `onReorderCommit` callback.

[Unreleased]: https://github.com/brennanMKE/SlidingTabs/compare/1.0.2...HEAD
[1.0.2]: https://github.com/brennanMKE/SlidingTabs/compare/1.0.1...1.0.2
[1.0.1]: https://github.com/brennanMKE/SlidingTabs/compare/1.0.0...1.0.1
[1.0.0]: https://github.com/brennanMKE/SlidingTabs/releases/tag/1.0.0
