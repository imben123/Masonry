//
//  Metrics.swift
//  Masonry
//
//  Created by Ben Davis on 18/06/2025.
//

import Foundation

public enum MasonryItemHeight: Int, CaseIterable, Sendable, CustomDebugStringConvertible {

  public var debugDescription: String {
    switch self {
    case .extraSmall: ".extraSmall"
    case .small: ".small"
    case .medium: ".medium"
    case .large: ".large"
    case .extraLarge: ".extraLarge"
    }
  }

  case extraSmall = 2, small = 3, medium = 4, large = 5, extraLarge = 6

  public var heightMultiplier: CGFloat {
    CGFloat(rawValue) / 4
  }
}

// MARK: -

enum MasonryItemStartPoint: Int, CaseIterable, Comparable, Equatable {
  case largeOffset = -2, smallOffset = -1, normal = 0, smallInset = 1, largeInset = 2, xLargeInset = 3, xxLargeInset = 4

  static func < (lhs: MasonryItemStartPoint, rhs: MasonryItemStartPoint) -> Bool {
    lhs.rawValue < rhs.rawValue
  }

  public var debugDescription: String {
    switch self {
    case .largeOffset: return "largeOffset"
    case .smallOffset: return "smallOffset"
    case .normal: return "normal"
    case .smallInset: return "smallInset"
    case .largeInset: return "largeInset"
    case .xLargeInset: return "xLargeInset"
    case .xxLargeInset: return "xxLargeInset"
    }
  }

  var yOffsetMultiplier: CGFloat {
    switch self {
    case .largeOffset: return -(2 / 4)
    case .smallOffset: return -(1 / 4)
    case .normal: return 0
    case .smallInset: return 1 / 4
    case .largeInset: return 2 / 4
    case .xLargeInset, .xxLargeInset:
      fatalError("Should never offset this much, this is just for gaps")
    }
  }

  static func + (lhs: MasonryItemStartPoint, rhs: MasonryItemHeight?) -> MasonryItemStartPoint? {
    let heightInt = rhs?.rawValue ?? 0
    return MasonryItemStartPoint(rawValue: lhs.rawValue + heightInt - 4)
  }

  static func - (lhs: MasonryItemStartPoint, rhs: Int) -> MasonryItemStartPoint? {
    return lhs + (-rhs)
  }

  static func + (lhs: MasonryItemStartPoint, rhs: Int) -> MasonryItemStartPoint? {
    return MasonryItemStartPoint(rawValue: lhs.rawValue + rhs - 4)
  }
}
