//
//  MasonryView.swift
//  Jotter
//
//  Created by Ben Davis on 14/06/2025.
//

import SwiftUI

public struct MasonryView<Item: MasonryItem & Sendable>: View {

  @State private var content: MasonryContent<Item>
  let width: CGFloat

  private let columnSpacing: CGFloat = 8
  private let itemSpacing: CGFloat = 8

  private var numberOfColumns: Int {
    Int(width / (standardItemHeight + columnSpacing))
  }

  private var columnWidth: CGFloat {
    (width / CGFloat(numberOfColumns)) - (columnSpacing * 2)
  }

  private let standardItemHeight: CGFloat = 100

  private var colors: [Color] {
    [.red, .blue, .green, .orange, .yellow, .purple]
  }

  public init(items: [Item], width: CGFloat) {
    let numberOfItemsPerRow = Int(width / (standardItemHeight + columnSpacing))
    self._content = State(initialValue: MasonryContent(items: items, numberOfItemsPerRow: numberOfItemsPerRow))
    self.width = width
  }

  public var body: some View {
    LazyVGrid(columns: columns, spacing: 0) {
      ForEach(content, id: \.self) { cell in
        ZStack(alignment: .top) {
          VStack(spacing: 0) {
            if cell.items.count >= 1 {
              self.cell(for: cell.items[0], index: cell.index, heightMultiplier: cell.itemHeights[0].heightMultiplier)
            }
            if cell.items.count == 2 {
              self.cell(for: cell.items[1], index: cell.index, heightMultiplier: cell.itemHeights[1].heightMultiplier)
            }
          }
        }
        .offset(y: standardItemHeight * cell.yOffsetMultiplier)
        .frame(width: columnWidth, height: standardItemHeight - itemSpacing, alignment: .top)
        .padding(.bottom, itemSpacing)
      }
    }
  }

  @ViewBuilder
  private func cell(for item: Item, index: Int, heightMultiplier: CGFloat) -> some View {
    (Text(String(describing: item)) + Text(" at index \(index)"))
      .frame(width: columnWidth,
             height: standardItemHeight * heightMultiplier - itemSpacing)
      .background(colors.randomElement())
      .cornerRadius(5)
      .padding(.bottom, itemSpacing)
  }

  private var columns: [GridItem] {
    return (0..<numberOfColumns).map { _ in
      GridItem(.fixed(columnWidth),
               spacing: columnSpacing,
               alignment: .top)
    }
  }
}

// MARK: -

public struct ExampleItem: MasonryItem, Sendable {
  let index: Int
  public var id: Int { index }
  public var preferredHeight: MasonryItemHeight {
//    Thread.sleep(forTimeInterval: 0.1)
    return .allCases.randomElement()!
//    .allCases[index % 4]
//    .extraLarge
  }

  public init(index: Int) {
    self.index = index
  }
}

public struct MasonryPreview: View {
  let items = (0..<10000).map(ExampleItem.init)
  public init() {}
  public var body: some View {
    GeometryReader { geometry in
      ScrollView {
        MasonryView(items: items, width: geometry.size.width)
      }
    }
    .frame(width: 600)
  }
}

#Preview {
  MasonryPreview()
}
