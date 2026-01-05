//
//  MasonryView.swift
//  Jotter
//
//  Created by Ben Davis on 14/06/2025.
//

import SwiftUI

public struct MasonryView<Item: MasonryItem, ItemView: View>: View {
  let items: [Item]
  let minItemWidth: CGFloat?
  let width: CGFloat?
  let itemView: (Item, MasonryItemHeight) -> ItemView

  public init(items: [Item],
              minItemWidth: CGFloat? = nil,
              width: CGFloat? = nil,
              @ViewBuilder itemView: @escaping (Item) -> ItemView) {
    self.items = items
    self.minItemWidth = minItemWidth
    self.width = width
    self.itemView = { item, _ in itemView(item) }
  }

  public init(items: [Item],
              minItemWidth: CGFloat? = nil,
              width: CGFloat? = nil,
              @ViewBuilder itemView: @escaping (Item, MasonryItemHeight) -> ItemView) {
    self.items = items
    self.minItemWidth = minItemWidth
    self.width = width
    self.itemView = itemView
  }

  public var body: some View {
    bodyWithoutPadding
      .padding(.vertical, -200)
      .contentMargins(.vertical, 200)
  }

  @ViewBuilder
  private var bodyWithoutPadding: some View {
    if let width {
      _MasonryView(items: items,
                   minItemWidth: minItemWidth,
                   itemView: itemView,
                   width: width)
        .frame(width: width)
    } else {
      GeometryReader { geometry in
        ScrollView {
          _MasonryView(items: items,
                       minItemWidth: minItemWidth,
                       itemView: itemView,
                       width: geometry.size.width)
          // Assert a brand new MasonryView if the number of columns changes
          .id(ItemWidthHasher(
            items: items,
            width: geometry.size.width,
            minItemWidth: minItemWidth
          ))
        }
      }
    }
  }
}

struct ItemWidthHasher<Item: Hashable & Sendable>: Hashable, Sendable {
  let items: [Item]
  let numOfCols: Int

  init(items: [Item], width: CGFloat, minItemWidth: CGFloat?) {
    self.items = items
    let minItemWidth = minItemWidth ?? width / 5
    let numberOfItemsPerRow = Int(width / minItemWidth)
    self.numOfCols = numberOfItemsPerRow
  }
}

struct _MasonryView<Item: MasonryItem, ItemView: View>: View {

  @Namespace private var namespace

  let items: [Item]
  let minItemWidth: CGFloat
  let itemView: (Item, MasonryItemHeight) -> ItemView

  @State private var content: MasonryContent<Item>
  let width: CGFloat

  private var numberOfColumns: Int {
    Int(width / minItemWidth)
  }

  private var cellSize: CGFloat {
    width / CGFloat(numberOfColumns)
  }

  init(items: [Item],
       minItemWidth: CGFloat?,
       itemView: @escaping (Item, MasonryItemHeight) -> ItemView,
       width: CGFloat) {
    let minItemWidth = minItemWidth ?? width / 5
    let numberOfItemsPerRow = Int(width / minItemWidth)
    let numberOfColumns = Int(width / minItemWidth)
    let cellSize = (width / CGFloat(numberOfColumns))
    self.items = items
    self.minItemWidth = minItemWidth
    self.width = width
    self._content = State(initialValue: MasonryContent(
      items: items,
      itemSize: cellSize,
      numberOfItemsPerRow: numberOfItemsPerRow
    ))
    self.itemView = itemView
  }

  var body: some View {
    LazyVGrid(columns: columns, spacing: 0) {
      ForEach(content, id: \.self) { cell in
        VStack(spacing: 0) {
          if cell.items.count >= 1 {
            MasonryCellView(item: cell.items[0],
                            cellSize: cellSize,
                            height: cell.itemHeights[0],
                            namespace: namespace,
                            content: itemView)
          }
          if cell.items.count == 2 {
            MasonryCellView(item: cell.items[1],
                            cellSize: cellSize,
                            height: cell.itemHeights[1],
                            namespace: namespace,
                            content: itemView)
          }
        }
        .offset(y: cellSize * cell.yOffsetMultiplier)
        .frame(width: cellSize, height: cellSize, alignment: .top)
      }
    }
    .onChange(of: items) { _, newValue in
      content.items = newValue
    }
    .onChange(of: numberOfColumns) { _, newValue in
      content.numberOfItemsPerRow = newValue
    }
  }

  private var columns: [GridItem] {
    return (0..<numberOfColumns).map { _ in
      GridItem(.fixed(cellSize),
               spacing: 0,
               alignment: .top)
    }
  }
}

// MARK: -

nonisolated public struct ExampleItem: MasonryItem {
  public let index: Int
  public let color: Color
  public var height: MasonryItemHeight?
  public var preferredHeight: MasonryItemHeight {
    return height ?? .extraSmall
  }
  public var id: Int { index }

  private static let colors: [Color] = [.red, .blue, .green, .orange, .yellow, .purple]

  public init(index: Int) {
    self.index = index
    self.height = MasonryItemHeight.allCases.randomElement()!
    self.color = Self.colors.randomElement()!
  }
}

public struct MasonryPreview: View {

  @State private var items: [ExampleItem] = []

  public init() {
    _items = State(initialValue: (0..<10000).map { ExampleItem(index: $0) })
  }

  public var body: some View {
    MasonryView(items: items) { item in
      VStack {
        Spacer()
        HStack {
          Spacer()
          Text("\(item.index)")
          Spacer()
        }
        Spacer()
      }
      .background(item.color)
      .cornerRadius(5)
    }
  }
}

#Preview {
  MasonryPreview()
}
