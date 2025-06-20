//
//  MasonryCell.swift
//  Masonry
//
//  Created by Ben Davis on 18/06/2025.
//

import Foundation

@MainActor
struct MasonryCell<Item: MasonryItem>: Sendable, Hashable {

  let index: Int
  let items: [Item]
  var startPoint: MasonryItemStartPoint
  var itemHeights: [MasonryItemHeight] = []

  // Used to make sure every gap is unique
  private let idIfGap: UUID?

  init(index: Int, items: [Item], startPoint: MasonryItemStartPoint, itemHeights: [MasonryItemHeight] = []) {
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
