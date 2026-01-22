//
//  KeyboardNavigationModifier.swift
//  Masonry
//
//  Created by Ben Davis on 22/01/2026.
//

import SwiftUI

@available(iOS 17.0, macOS 14.0, *)
struct KeyboardNavigationModifier<Item: MasonryItem>: ViewModifier {
  var focusedItem: FocusState<Item.ID?>.Binding
  let content: MasonryContent<Item>
  let numberOfColumns: Int

  @ViewBuilder
  func body(content view: Content) -> some View {
    view
      .onKeyPress(.leftArrow) { handleNavigation(.left) }
      .onKeyPress(.rightArrow) { handleNavigation(.right) }
      .onKeyPress(.upArrow) { handleNavigation(.up) }
      .onKeyPress(.downArrow) { handleNavigation(.down) }
  }

  private enum Direction {
    case left, right, up, down
  }

  private func handleNavigation(_ direction: Direction) -> KeyPress.Result {
    guard let currentID = focusedItem.wrappedValue,
//          let currentIndex = content.items.firstIndex(where: { $0.id == currentID }),
          let cellIndex = content.firstIndex(where: { $0.items.map(\.id).contains(currentID) }) else {
      // No focus - focus first item if available
      if let firstItemID = content.items.first?.id {
        focusedItem.wrappedValue = firstItemID
        return .handled
      }
      return .ignored
    }

    let column = cellIndex % numberOfColumns
    let row = cellIndex / numberOfColumns

    print("column: \(column), row: \(row)")

//    guard let currentID = focusedItem.wrappedValue,
//          let currentPosition = content.cellPosition(for: currentID) else {
//      // No focus - focus first item if available
//      if let firstItemId = content.itemToSelect(at: 0) {
//        focusedItem.wrappedValue = firstItemId
//        return .handled
//      }
//      return .ignored
//    }
//
//    let targetPosition: Int
//    let preferLastItem: Bool

    switch direction {
    case .right:
      let targetColumn = (column + 1) % numberOfColumns
      var targetRow = targetColumn == 0 ? row + 1 : row
      var cellIndex = targetRow * numberOfColumns + targetColumn
      var cell = content[cellIndex]
      guard !cell.pendingContent else {
        return .ignored
      }

      var item: Item?
      // Handle gap
      if cell.items.isEmpty {
        targetRow -= 1
        cellIndex = targetRow * numberOfColumns + targetColumn
        cell = content[cellIndex]
        item = cell.items.last
      } else {
        item = cell.items.first
      }
      guard let item else {
        return .ignored
      }
      focusedItem.wrappedValue = item.id
      return .handled
    case .left, .up, .down:
      break
//    case .left:
//      let column = currentPosition % numberOfColumns
//      if column == 0 {
//        return .ignored // Already at left edge
//      }
//      targetPosition = currentPosition - 1
//      preferLastItem = true // Select last item when moving left (for visual continuity)
//
//    case .right:
//      let column = currentPosition % numberOfColumns
//      if column >= numberOfColumns - 1 {
//        return .ignored // Already at right edge
//      }
//      targetPosition = currentPosition + 1
//      preferLastItem = false
//
//    case .up:
//      if currentPosition < numberOfColumns {
//        return .ignored // Already at top
//      }
//      targetPosition = currentPosition - numberOfColumns
//      preferLastItem = true // Select last item when moving up (bottom of cell above)
//
//    case .down:
//      targetPosition = currentPosition + numberOfColumns
//      preferLastItem = false
//    }
//
//    if let newId = content.itemToSelect(at: targetPosition, preferLastItem: preferLastItem) {
//      focusedItem.wrappedValue = newId
//      return .handled
    }

    return .ignored
  }
}

extension View {
  @ViewBuilder
  func keyboardNavigation<Item: MasonryItem>(
    focusedItem: FocusState<Item.ID?>.Binding,
    content: MasonryContent<Item>,
    numberOfColumns: Int
  ) -> some View {
    if #available(iOS 17.0, macOS 14.0, *) {
      self.modifier(KeyboardNavigationModifier(
        focusedItem: focusedItem,
        content: content,
        numberOfColumns: numberOfColumns
      ))
    } else {
      self
    }
  }
}
