//
//  MasonryContent.swift
//  Masonry
//
//  Created by Ben Davis on 14/06/2025.
//

import Foundation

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
    let finalPosition = Swift.min(position, endIndex)
    guard cells.count <= finalPosition else { return }
//    print("Computing cells up to \(finalPosition)")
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
