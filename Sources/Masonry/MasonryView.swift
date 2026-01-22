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
  let spacing: CGFloat
  let itemView: (Item, MasonryItemHeight, Binding<Bool>) -> ItemView
  @Binding var selection: Set<Item.ID>

  @State private var itemSizeChangeTrigger = UUID()

  public init(items: [Item],
              selection: Binding<Set<Item.ID>>,
              minItemWidth: CGFloat? = nil,
              width: CGFloat? = nil,
              spacing: CGFloat = 8,
              @ViewBuilder itemView: @escaping (Item, Binding<Bool>) -> ItemView) {
    self.items = items
    self._selection = selection
    self.minItemWidth = minItemWidth
    self.width = width
    self.spacing = spacing
    self.itemView = { item, _, isSelected in itemView(item, isSelected) }
  }

  public init(items: [Item],
              selection: Binding<Set<Item.ID>>,
              minItemWidth: CGFloat? = nil,
              width: CGFloat? = nil,
              spacing: CGFloat = 8,
              @ViewBuilder itemView: @escaping (Item, MasonryItemHeight, Binding<Bool>) -> ItemView) {
    self.items = items
    self._selection = selection
    self.minItemWidth = minItemWidth
    self.width = width
    self.spacing = spacing
    self.itemView = itemView
  }

  public var body: some View {
    bodyWithoutPadding
      .padding(.vertical, -(minItemWidth ?? 200) * 2)
      .contentMargins(.vertical, (minItemWidth ?? 200) * 2)
  }

  @ViewBuilder
  private var bodyWithoutPadding: some View {
    if let width {
      _MasonryView(
        items: items,
        selection: $selection,
        metrics: MasonryViewMetrics(width: width,
                                    minItemWidth: minItemWidth,
                                    spacing: spacing),
        reloadContent: { self.itemSizeChangeTrigger = UUID() },
        itemView: itemView
      )
      .frame(width: width)
    } else {
      GeometryReader { geometry in
        ScrollView {
          _MasonryView(
            items: items,
            selection: $selection,
            metrics: MasonryViewMetrics(width: geometry.size.width - 16,
                                        minItemWidth: minItemWidth,
                                        spacing: spacing),
            reloadContent: { self.itemSizeChangeTrigger = UUID() },
            itemView: itemView
          )
          // Assert a brand new MasonryView if the number of columns changes
          .id(MasonryViewIdentifier(
            itemSizeChangeTrigger: itemSizeChangeTrigger,
            items: items,
            width: geometry.size.width - 16,
            spacing: spacing,
            minItemWidth: minItemWidth
          ))
          .padding(.horizontal, 8)
        }
      }
    }
  }
}

struct MasonryViewIdentifier<Item: Hashable & Sendable>: Hashable, Sendable {
  let itemSizeChangeTrigger: UUID
  let items: [Item]
  let numOfCols: Int

  init(itemSizeChangeTrigger: UUID,
       items: [Item],
       width: CGFloat,
       spacing: CGFloat,
       minItemWidth: CGFloat?) {
    self.itemSizeChangeTrigger = itemSizeChangeTrigger
    self.items = items
    let minItemWidth = minItemWidth ?? (width - spacing * 4) / 5
    let numberOfItemsPerRow = Int(width / (minItemWidth + spacing))
    self.numOfCols = numberOfItemsPerRow
  }
}

struct _MasonryView<Item: MasonryItem, ItemView: View>: View {

  @Namespace private var namespace

  let metrics: MasonryViewMetrics
  let reloadContent: () -> Void
  let itemView: (Item, MasonryItemHeight, Binding<Bool>) -> ItemView
  @Binding var selection: Set<Item.ID>

  @StateObject private var content: MasonryContent<Item>

  private var numberOfColumns: Int { metrics.numberOfColumns }
  private var spacing: CGFloat { metrics.spacing }
  private var cellHeight: CGFloat { metrics.cellHeight }
  private var cellWidth: CGFloat { metrics.cellWidth }
  private var cellSize: CGSize { metrics.cellSize }

  init(items: [Item],
       selection: Binding<Set<Item.ID>>,
       metrics: MasonryViewMetrics,
       reloadContent: @escaping () -> Void,
       itemView: @escaping (Item, MasonryItemHeight, Binding<Bool>) -> ItemView) {
    self.metrics = metrics
    self.reloadContent = reloadContent
    self.itemView = itemView
    self._selection = selection
    self._content = StateObject(wrappedValue: MasonryContent(
      items: items,
      numberOfItemsPerRow: metrics.numberOfColumns
    ))
  }

  var body: some View {
    LazyVGrid(columns: columns, spacing: 0) {
      ForEach(content, id: \.self) { cell in
        VStack(spacing: 0) {
          if cell.items.count >= 1 {
            MasonryItemView(item: cell.items[0],
                            isSelected: $selection.contains(cell.items[0].id, unique: true),
                            cellSize: cellSize,
                            spacing: spacing,
                            height: cell.itemHeights[0],
                            namespace: namespace,
                            content: itemView,
                            requestHeightUpdate: reloadContent)

          }
          if cell.items.count == 2 {
            MasonryItemView(item: cell.items[1],
                            isSelected: $selection.contains(cell.items[1].id, unique: true),
                            cellSize: cellSize,
                            spacing: spacing,
                            height: cell.itemHeights[1],
                            namespace: namespace,
                            content: itemView,
                            requestHeightUpdate: reloadContent)
          }
        }
        .offset(y: cellHeight * cell.yOffsetMultiplier)
        .frame(width: cellWidth, height: cellHeight, alignment: .top)
      }
    }
  }

  private func toggleSelection(for id: Item.ID) {
    if selection.contains(id) {
      selection.remove(id)
    } else {
      selection.insert(id)
    }
  }

  private var columns: [GridItem] {
    return (0..<numberOfColumns).map { _ in
      GridItem(.fixed(cellWidth),
               spacing: spacing,
               alignment: .top)
    }
  }
}

extension Binding where Value: SetAlgebra {
  func contains(_ element: Value.Element, unique: Bool = false) -> Binding<Bool> {
    Binding<Bool>(
      get: {
        self.wrappedValue.contains(element)
      },
      set: { isOn in
        if isOn {
          if unique {
            self.wrappedValue = Value.init([element])
          } else {
            self.wrappedValue.insert(element)
          }
        } else {
          self.wrappedValue.remove(element)
        }
      }
    )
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
  @State private var selection: Set<Int> = []

  public init() {
    _items = State(initialValue: (0..<10000).map { ExampleItem(index: $0) })
  }

  public var body: some View {
    VStack {
      Text("Selected: \(selection.count) items")
        .padding()
      MasonryView(items: items, selection: $selection) { item, isSelected in
        VStack {
          Spacer()
          HStack {
            Spacer()
            Text("\(item.index)")
            Spacer()
          }
          Spacer()
        }
        .background(isSelected.wrappedValue ? Color.gray : item.color)
        .cornerRadius(5)
        .overlay(
          RoundedRectangle(cornerRadius: 5)
            .stroke(isSelected.wrappedValue ? Color.blue : Color.clear, lineWidth: 3)
        )
      }
    }
  }
}

// #Preview {
//   MasonryPreview()
// }
