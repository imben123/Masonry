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
  let spacing: CGFloat

  init(width: CGFloat, minItemWidth: CGFloat? = nil, spacing: CGFloat = 8) {
    self.width = width
    self.minItemWidth = minItemWidth ?? (width - spacing * 4) / 5
    self.spacing = spacing
  }

  var numberOfColumns: Int {
    Int(width / (minItemWidth + spacing))
  }

  var cellHeight: CGFloat {
    width / CGFloat(numberOfColumns)
  }

  var cellWidth: CGFloat {
    let totalSpacing = spacing * CGFloat(numberOfColumns - 1)
    return (width - totalSpacing) / CGFloat(numberOfColumns)
  }

  var cellSize: CGSize {
    CGSize(width: cellWidth, height: cellHeight)
  }
}
