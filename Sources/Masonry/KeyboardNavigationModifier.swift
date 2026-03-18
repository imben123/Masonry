//
//  KeyboardNavigationModifier.swift
//  Masonry
//
//  Created by Ben Davis on 22/01/2026.
//

import SwiftUI

@available(iOS 17.0, macOS 14.0, *)
struct KeyboardNavigationModifier<Item: MasonryItem>: ViewModifier {
  @Binding var selection: Set<Item.ID>
  let content: MasonryContent<Item>
  let numberOfColumns: Int
  let scrollProxy: ScrollViewProxy?

  /// Tracks the current navigation position during a key-hold session.
  /// This is needed because the selection binding doesn't update between rapid key repeats.
  @State private var navigationAnchor: Item.ID?

  @ViewBuilder
  func body(content view: Content) -> some View {
    view
      .onKeyPress(.leftArrow, phases: [.down, .repeat]) { press in handleNavigation(.left, phase: press.phase) }
      .onKeyPress(.rightArrow, phases: [.down, .repeat]) { press in handleNavigation(.right, phase: press.phase) }
      .onKeyPress(.upArrow, phases: [.down, .repeat]) { press in handleNavigation(.up, phase: press.phase) }
      .onKeyPress(.downArrow, phases: [.down, .repeat]) { press in handleNavigation(.down, phase: press.phase) }
      .onKeyPress(.escape) {
        guard !selection.isEmpty else {
          return .ignored
        }
        selection.removeAll()
        return .handled
      }
  }

  private enum Direction {
    case left, right, up, down
  }

  /// Returns the anchor item ID for navigation based on direction.
  /// For right/down: use item with max index. For left/up: use item with min index.
  private func anchorItemID(for direction: Direction) -> Item.ID? {
    guard !selection.isEmpty else { return nil }

    let selectedIndices = selection.compactMap { id in
      content.items.firstIndex(where: { $0.id == id })
    }
    guard !selectedIndices.isEmpty else { return nil }

    switch direction {
    case .right, .down:
      guard let maxIndex = selectedIndices.max() else { return nil }
      return content.items[maxIndex].id
    case .left, .up:
      guard let minIndex = selectedIndices.min() else { return nil }
      return content.items[minIndex].id
    }
  }

  private func select(_ itemID: Item.ID) {
    selection = [itemID]
    navigationAnchor = itemID
    if let scrollProxy {
      content.safeScroll(to: itemID, scrollProxy: scrollProxy)
    }
  }

  private func handleNavigation(_ direction: Direction, phase: KeyPress.Phases) -> KeyPress.Result {
    // On initial press, sync navigation anchor from selection
    // On repeat, use the existing navigation anchor
    let currentID: Item.ID?
    if phase == .down {
      currentID = anchorItemID(for: direction)
      navigationAnchor = currentID
    } else {
      currentID = navigationAnchor
    }

    guard let currentID,
          let cellIndex = content.firstIndex(where: { $0.items.map(\.id).contains(currentID) }) else {
      // No selection - select first item if available
      if let firstItemID = content.items.first?.id {
        select(firstItemID)
        return .handled
      }
      return .ignored
    }

    let column = cellIndex % numberOfColumns
    let row = cellIndex / numberOfColumns
    let cell = content[cellIndex]
    let numberOfItemsInCell = cell.items.count
    let indexInCell = cell.items.firstIndex(where: { $0.id == currentID })!

    var item: Item?

    switch direction {
    case .right:
      if column == numberOfColumns - 1 {
        return .ignored
      }
      let targetColumn = (column + 1) % numberOfColumns
      var targetRow = row
      var cellIndex = targetRow * numberOfColumns + targetColumn
      var cell = content[cellIndex]
      guard !cell.pendingContent else {
        return .ignored
      }

      // Handle gap
      if cell.items.isEmpty {
        targetRow -= 1
        cellIndex = targetRow * numberOfColumns + targetColumn
        cell = content[cellIndex]
        item = cell.items.last
      } else {
        item = cell.items.first
      }

    case .left:
      if column == 0 {
        return .ignored
      }
      let targetColumn = (column - 1) % numberOfColumns
      var targetRow = row
      var cellIndex = targetRow * numberOfColumns + targetColumn
      var cell = content[cellIndex]
      guard !cell.pendingContent else {
        return .ignored
      }

      // Handle gap
      if cell.items.isEmpty {
        targetRow -= 1
        cellIndex = targetRow * numberOfColumns + targetColumn
        cell = content[cellIndex]
        item = cell.items.last
      } else {
        if indexInCell == 0 {
          item = cell.items.first
        } else {
          item = cell.items.last
        }
      }

    case .up:
      let targetColumn = column
      if indexInCell == 0 {
        var targetRow = row - 1
        var cellIndex = targetRow * numberOfColumns + targetColumn
        var cell = content[cellIndex]
        guard !cell.pendingContent else {
          return .ignored
        }

        // Handle gap
        if cell.items.isEmpty {
          targetRow -= 1
          cellIndex = targetRow * numberOfColumns + targetColumn
          cell = content[cellIndex]
        }
        item = cell.items.last
      } else {
        item = cell.items[indexInCell - 1]
      }

    case .down:
      let targetColumn = column
      if indexInCell == (numberOfItemsInCell - 1) {
        var targetRow = row + 1
        var cellIndex = targetRow * numberOfColumns + targetColumn
        var cell = content[cellIndex]
        guard !cell.pendingContent else {
          return .ignored
        }

        // Handle gap
        if cell.items.isEmpty {
          targetRow += 1
          cellIndex = targetRow * numberOfColumns + targetColumn
          cell = content[cellIndex]
        }
        item = cell.items.first
      } else {
        item = cell.items[indexInCell + 1]
      }
    }
    guard let item else {
      return .ignored
    }
    select(item.id)
    return .handled
  }
}

extension View {
  @ViewBuilder
  func keyboardNavigation<Item: MasonryItem>(
    selection: Binding<Set<Item.ID>>,
    content: MasonryContent<Item>,
    numberOfColumns: Int,
    scrollProxy: ScrollViewProxy?
  ) -> some View {
    if #available(iOS 17.0, macOS 14.0, *) {
      self.modifier(KeyboardNavigationModifier(
        selection: selection,
        content: content,
        numberOfColumns: numberOfColumns,
        scrollProxy: scrollProxy
      ))
    } else {
      self
    }
  }
}
