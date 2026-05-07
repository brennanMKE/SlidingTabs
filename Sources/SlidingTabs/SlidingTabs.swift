// SlidingTabs — a Safari-style horizontal tab bar with drag-to-reorder.
//
// Public surface:
//
// - `SlidingTabBar<Item, Chip>` — the generic reorderable bar. You own the
//   `[Item]` array and the active selection; you supply a chip view per item.
// - `DefaultTabChip` — an optional drop-in chip with active highlight, close
//   button, and unseen-changes dot. Use it directly or build your own.
//
// The drag mechanic (phantom-slot, ghost + placeholder) lives in
// `SlidingTabBar.swift`. See the doc comment there.
