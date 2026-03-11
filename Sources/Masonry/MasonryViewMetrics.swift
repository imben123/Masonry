//
//  MasonryViewMetrics.swift
//  Masonry
//
//  Created by Ben Davis on 09/01/2026.
//

import Foundation

struct MasonryViewMetrics {
  let width: CGFloat
  let minItemWidth: CGFloat
  let maxItemWidth: CGFloat
  let minSpacing: CGFloat

  init(width: CGFloat,
       minItemWidth: CGFloat? = nil,
       maxItemWidth: CGFloat? = nil,
       spacing: CGFloat = 8) {
    self.width = width
    self.minItemWidth = minItemWidth ?? (width - spacing * 4) / 5
    self.maxItemWidth = maxItemWidth ?? (width - spacing * 4)
    self.minSpacing = spacing
  }

  var horizontalSpacing: CGFloat {
    (width - (cellWidth * CGFloat(numberOfColumns))) / CGFloat(numberOfColumns)
  }

  var verticalSpacing: CGFloat {
    minSpacing
  }

  var numberOfColumns: Int {
    Int(width / (minItemWidth + minSpacing))
  }

  var cellHeight: CGFloat {
    // cells should be square (except width takes spacing into account)
    let result = width / CGFloat(numberOfColumns)
    return min(maxItemWidth, result)
  }

  var cellWidth: CGFloat {
    let totalSpacing = minSpacing * CGFloat(numberOfColumns - 1)
    let result = (width - totalSpacing) / CGFloat(numberOfColumns)
    return min(maxItemWidth, result)
  }

  var cellSize: CGSize {
    CGSize(width: cellWidth, height: cellHeight)
  }
}
