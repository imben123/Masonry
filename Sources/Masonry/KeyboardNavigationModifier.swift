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
    let cell = content[cellIndex]
    let numberOfItemsInCell = cell.items.count
    let indexInCell = cell.items.firstIndex(where: { $0.id == currentID })!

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
        if indexInCell == 0 {
          item = cell.items.first
        } else {
          item = cell.items.last
        }
      }
      guard let item else {
        return .ignored
      }
      focusedItem.wrappedValue = item.id
      return .handled

    case .left:
      let targetColumn = (column - 1) % numberOfColumns
      var targetRow = column == 0 ? row - 1 : row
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
        if indexInCell == 0 {
          item = cell.items.first
        } else {
          item = cell.items.last
        }
      }
      guard let item else {
        return .ignored
      }
      focusedItem.wrappedValue = item.id
      return .handled

    case .up:
      let targetColumn = column
      var item: Item?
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
      guard let item else {
        return .ignored
      }
      focusedItem.wrappedValue = item.id
      return .handled

    case .down:
      let targetColumn = column
      var item: Item?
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
      guard let item else {
        return .ignored
      }
      focusedItem.wrappedValue = item.id
      return .handled
    }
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
