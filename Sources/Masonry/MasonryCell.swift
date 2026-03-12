//
//  MasonryCell.swift
//  Masonry
//
//  Created by Ben Davis on 18/06/2025.
//

import Foundation

struct MasonryCell<Item: MasonryItem>: Hashable, Identifiable {

  let pendingContent: Bool
  let index: Int
  let items: [Item]
  var startPoint: MasonryItemStartPoint
  var itemHeights: [MasonryItemHeight] = []

  // Used to make sure every gap is unique
  private let idIfGap: UUID?

  var id: Int {
    var hasher = Hasher()
    for item in items {
      hasher.combine(item.id)
    }
    if let idIfGap, items.isEmpty {
      hasher.combine(idIfGap)
    }
    return hasher.finalize()
  }

  static func pendingCell(index: Int) -> MasonryCell<Item> {
    MasonryCell(pendingContent: true, index: index)
  }

  init(index: Int, items: [Item], startPoint: MasonryItemStartPoint, itemHeights: [MasonryItemHeight] = []) {
    self.init(pendingContent: false, index: index, items: items, startPoint: startPoint, itemHeights: itemHeights)
  }

  private init(pendingContent: Bool,
               index: Int,
               items: [Item] = [],
               startPoint: MasonryItemStartPoint = .normal,
               itemHeights: [MasonryItemHeight] = []) {
    self.pendingContent = pendingContent
    self.index = index
    self.items = items
    self.startPoint = startPoint
    self.itemHeights = itemHeights
    self.idIfGap = items.isEmpty ? UUID() : nil
  }

  var nextItemStartPoint: MasonryItemStartPoint {
    var result = startPoint.rawValue
    for height in itemHeights {
      result += height.rawValue
    }
    result -= 4
    return MasonryItemStartPoint(rawValue: result) ?? .normal
  }

  var yOffsetMultiplier: CGFloat {
    if items.isEmpty {
      return 0
    } else {
      return startPoint.yOffsetMultiplier
    }
  }
}
