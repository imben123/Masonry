//
//  MasonryItem.swift
//  Masonry
//
//  Created by Ben Davis on 18/06/2025.
//

import Foundation

public protocol MasonryItem: Hashable, Identifiable, Sendable {
  @MainActor var preferredHeight: MasonryItemHeight { get }
}
