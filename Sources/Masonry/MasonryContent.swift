//
//  MasonryContent.swift
//  Masonry
//
//  Created by Ben Davis on 14/06/2025.
//

import Foundation
import SwiftUI

final class MasonryContent<Item: MasonryItem>: @preconcurrency RandomAccessCollection, ObservableObject {

  @Published var items: [Item] {
    didSet {
      gapPositions = []
      sharedCellPositions = []
      cells = []
    }
  }
  var numberOfItemsPerRow: Int {
    didSet {
      gapPositions = []
      sharedCellPositions = []
      cells = []
    }
  }

  private var gapPositions: [Int] = []
  private var sharedCellPositions: [Int] = []
  private var cells: [MasonryCell<Item>] = []
  private var itemsComputed: Set<Item.ID> = []
  private var preventCellComputingAfter: Int?
  private var reenableCellComputingAfterItem: Item.ID?

  private var allGapPositions: [Int] {
    let numberOfCells = items.count + gapPositions.count - sharedCellPositions.count
    var additionalGaps = numberOfCells % Swift.max(numberOfItemsPerRow, 1)
    if additionalGaps == 0 {
      additionalGaps = numberOfItemsPerRow
    }
    return gapPositions + (numberOfCells ..< numberOfCells + additionalGaps).map(\.self)
  }

  let startIndex: Int = 0
  var endIndex: Int { items.count + allGapPositions.count - sharedCellPositions.count }

  init(items: [Item], numberOfItemsPerRow: Int) {
    self.numberOfItemsPerRow = Swift.min(Swift.max(numberOfItemsPerRow, 1), 100)
    self.items = items
  }

  // Workaround for a Swift optimizer crash in Release builds when optimizing the
  // synthesized deinitializer under default MainActor isolation.
  nonisolated deinit {
    // Intentionally empty.
  }

  func invalidateLayout(from item: Item) {
    guard let cellIndex = cells.firstIndex(where: { $0.items.contains(item) }) else {
      return
    }
    objectWillChange.send()
    if cellIndex < cells.count {
      cells.removeSubrange(cellIndex..<cells.count)
    }
    gapPositions.removeAll { $0 >= cellIndex }
    sharedCellPositions.removeAll { $0 >= cellIndex }
  }

  subscript(position: Int) -> MasonryCell<Item> {
    computeCellsForPositions(upTo: position)
    return cells[safe: position] ?? .pendingCell(index: position)
  }

  func computeCellsForPositions(upTo position: Int) {
    let finalPosition = Swift.min(position, preventCellComputingAfter ?? endIndex)
    guard cells.count <= finalPosition else { return }
    for position in cells.count...finalPosition {
      let startPoint = self.startPoint(at: position)
      guard let itemIndex = indexOfFirstItem(at: position) else {
        // It's a gap
        cells.append(MasonryCell(index: position, items: [], startPoint: startPoint))
        continue
      }

      let item = items[itemIndex]
      let itemHeight = item.preferredHeight

      let cell: MasonryCell<Item>
      if (startPoint.rawValue + itemHeight.rawValue) <= 2, itemIndex + 1 < items.count {
        sharedCellPositions.append(position)

        let nextItem = items[itemIndex + 1]
        let nextItemHeight = nextItem.preferredHeight

        // We can fit another item
        cell = MasonryCell(
          index: position,
          items: [item, nextItem],
          startPoint: startPoint,
          itemHeights: [itemHeight, nextItemHeight]
        )
      } else {
        // Fits just one item
        cell = MasonryCell(
          index: position,
          items: [item],
          startPoint: startPoint,
          itemHeights: [itemHeight]
        )
      }
      cells.append(cell)
      for item in cell.items {
        itemsComputed.insert(item.id)
      }

      let positionBelow = position + numberOfItemsPerRow
      if cell.nextItemStartPoint > .largeInset, !allGapPositions.contains(positionBelow) {
        // Overflowing beyond mid-point in next cell so we must add a gap
        gapPositions.append(positionBelow)
      }
    }
  }

  private func startPoint(at index: Int) -> MasonryItemStartPoint {
    guard index >= numberOfItemsPerRow else {
      return .normal
    }
    let previousItemIndex = index - numberOfItemsPerRow
    let metrics = cells[previousItemIndex]
    return metrics.nextItemStartPoint
  }

  private func firstItem(at position: Int) -> Item? {
    guard let index = indexOfFirstItem(at: position) else {
      return nil
    }
    return items[index]
  }

  private func indexOfFirstItem(at position: Int) -> Int? {
    guard !allGapPositions.contains(position) else {
      return nil
    }
    var numberOfGapsBeforePosition = 0
    for gapPosition in gapPositions {
      if gapPosition > position {
        break
      }
      numberOfGapsBeforePosition += 1
    }
    var numberOfSharedCells = 0
    for sharedCellPosition in sharedCellPositions {
      if sharedCellPosition >= position {
        break
      }
      numberOfSharedCells += 1
    }
    let resultIndex = position - numberOfGapsBeforePosition + numberOfSharedCells
    guard resultIndex < items.count else {
      return nil
    }
    return resultIndex
  }

  func index(_ i: Int, offsetBy distance: Int) -> Int {
    // Implementing this here as default Collection implementation
    // will attempt to check the bounds in advance.
    // As we dynamically resize this collection we want to never
    // throw errors and just act like we're infinitly large
    return i + distance
  }

  func index(after i: Int) -> Int {
    // Implementing this here as default Collection implementation
    // will attempt to check the bounds in advance.
    // As we dynamically resize this collection we want to never
    // throw errors and just act like we're infinitly large
    return i + 1
  }

  // MARK: - Navigation

  /// Finds the cell position that contains the item with the given ID
  func cellPosition(for itemID: Item.ID) -> Int? {
    guard items.contains(where: { $0.id == itemID }) else {
      return nil
    }
    for (position, cell) in cells.enumerated() {
      if cell.items.contains(where: { $0.id == itemID }) {
        return position
      }
    }
    return nil
  }

  /// Returns the item ID to select when navigating to the target position.
  /// If the target is a gap, returns the last item from the cell above the gap.
  /// If the target has items, returns the appropriate item based on navigation direction.
  func itemToSelect(at targetPosition: Int, preferLastItem: Bool = false) -> Item.ID? {
    guard targetPosition >= 0 && targetPosition < endIndex else {
      return nil
    }
    computeCellsForPositions(upTo: targetPosition)
    let targetCell = cells[safe: targetPosition]

    if let targetCell, !targetCell.items.isEmpty {
      // Cell has items - select first or last based on preference
      if preferLastItem, let lastItem = targetCell.items.last {
        return lastItem.id
      }
      return targetCell.items.first?.id
    }

    // It's a gap - find the item that created it (in the cell above)
    let cellAboveGap = targetPosition - numberOfItemsPerRow
    guard cellAboveGap >= 0 else {
      return nil
    }
    computeCellsForPositions(upTo: cellAboveGap)
    guard let aboveCell = cells[safe: cellAboveGap], !aboveCell.items.isEmpty else {
      return nil
    }
    // Return the last item in the cell above (the tall item that overflows)
    return aboveCell.items.last?.id
  }

  func itemDidAppear(itemID: Item.ID) {
    if reenableCellComputingAfterItem == nil || reenableCellComputingAfterItem == itemID {
      preventCellComputingAfter = nil
    }
  }

  private var safeScrollUUID = UUID()
  func safeScroll(to item: Item.ID, scrollProxy: ScrollViewProxy) {
    if itemsComputed.contains(item), let position = self.cellPosition(for: item) {
      preventCellComputingAfter = position + 20
      reenableCellComputingAfterItem = item
      scrollProxy.scrollTo(item)
      let uuid = UUID()
      safeScrollUUID = uuid
      DispatchQueue.main.async { [self] in
        if safeScrollUUID == uuid {
          preventCellComputingAfter = nil
        }
      }
    }
  }
}

extension Array {
  subscript(safe index: Int) -> Element? {
    if index >= 0 && index < count {
      return self[index]
    } else {
      return nil
    }
  }
}
