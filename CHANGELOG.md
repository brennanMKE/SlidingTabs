# Changelog

All notable changes to SlidingTabs are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-05-07

### Added

- `SlidingTabBar<Item, Chip>` — Safari-style horizontal tab bar with drag-to-reorder, generic over your `Identifiable` item and chip view.
- `DefaultTabChip` — drop-in chip with active highlight, optional close button, and unseen-changes dot.
- Phantom-slot, ghost + placeholder reorder mechanic with per-chip width measurement via `onGeometryChange`.
- Optional `onAdd` "+" button and `onReorderCommit` callback.

[Unreleased]: https://github.com/brennanMKE/SlidingTabs/compare/1.0.0...HEAD
[1.0.0]: https://github.com/brennanMKE/SlidingTabs/releases/tag/1.0.0
