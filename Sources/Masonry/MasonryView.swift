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
  let maxItemWidth: CGFloat?
  let width: CGFloat?
  let spacing: CGFloat
  @Binding var selection: Set<Item.ID>
  let itemView: (Item, MasonryItemHeight, Bool) -> ItemView

  @State private var itemSizeChangeTrigger = UUID()

  @State private var skipFirstWidthPass = true
  @State private var visibleCellIDs: Set<Int> = []

  public init(items: [Item],
              minItemWidth: CGFloat? = nil,
              maxItemWidth: CGFloat? = nil,
              width: CGFloat? = nil,
              spacing: CGFloat = 8,
              selection: Binding<Set<Item.ID>>,
              @ViewBuilder itemView: @escaping (Item, Bool) -> ItemView) {
    self.items = items
    self.minItemWidth = minItemWidth
    self.maxItemWidth = maxItemWidth
    self.width = width
    self.spacing = spacing
    self._selection = selection
    self.itemView = { item, _, isSelected in itemView(item, isSelected) }
  }

  public init(items: [Item],
              minItemWidth: CGFloat? = nil,
              maxItemWidth: CGFloat? = nil,
              width: CGFloat? = nil,
              spacing: CGFloat = 8,
              selection: Binding<Set<Item.ID>>,
              @ViewBuilder itemView: @escaping (Item, MasonryItemHeight, Bool) -> ItemView) {
    self.items = items
    self.minItemWidth = minItemWidth
    self.maxItemWidth = maxItemWidth
    self.width = width
    self.spacing = spacing
    self._selection = selection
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
        metrics: MasonryViewMetrics(width: width,
                                    minItemWidth: minItemWidth,
                                    maxItemWidth: maxItemWidth,
                                    spacing: spacing),
        selection: $selection,
        visibleCellIDs: $visibleCellIDs,
        scrollProxy: nil,
        reloadContent: { self.itemSizeChangeTrigger = UUID() },
        itemView: itemView
      )
      .frame(width: width)
    } else {
      GeometryReader { geometry in
        let width = geometry.size.width - 16
        let identifier = MasonryViewIdentifier(
          itemSizeChangeTrigger: itemSizeChangeTrigger,
          items: items,
          width: width,
          spacing: spacing,
          minItemWidth: minItemWidth
        )

        ScrollViewReader { scrollProxy in
          ScrollView {
            _MasonryView(
              items: items,
              metrics: MasonryViewMetrics(width: width,
                                          minItemWidth: minItemWidth,
                                          maxItemWidth: maxItemWidth,
                                          spacing: spacing),
              selection: $selection,
              visibleCellIDs: $visibleCellIDs,
              scrollProxy: scrollProxy,
              reloadContent: { self.itemSizeChangeTrigger = UUID() },
              itemView: itemView
            )
            // Assert a brand new MasonryView if the number of columns changes
            .id(identifier)
            .padding(.horizontal, 8)
          }
          .onChange(of: width) { oldValue, newValue in
            guard newValue > 10 else {
              return
            }
            if skipFirstWidthPass {
              skipFirstWidthPass = false
              return
            }
            if let firstVisibleCellID = visibleCellIDs.min() {
              scrollProxy.scrollTo(firstVisibleCellID, anchor: .top)
            }
          }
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
  @Binding var selection: Set<Item.ID>
  @Binding var visibleCellIDs: Set<Int>
  let scrollProxy: ScrollViewProxy?
  let reloadContent: () -> Void
  let itemView: (Item, MasonryItemHeight, Bool) -> ItemView

  @StateObject private var content: MasonryContent<Item>

  private var numberOfColumns: Int { metrics.numberOfColumns }
  private var horizontalSpacing: CGFloat { metrics.horizontalSpacing }
  private var cellHeight: CGFloat { metrics.cellHeight }
  private var cellWidth: CGFloat { metrics.cellWidth }
  private var cellSize: CGSize { metrics.cellSize }

  init(items: [Item],
       metrics: MasonryViewMetrics,
       selection: Binding<Set<Item.ID>>,
       visibleCellIDs: Binding<Set<Int>>,
       scrollProxy: ScrollViewProxy?,
       reloadContent: @escaping () -> Void,
       itemView: @escaping (Item, MasonryItemHeight, Bool) -> ItemView) {
    self.metrics = metrics
    self._selection = selection
    self._visibleCellIDs = visibleCellIDs
    self.scrollProxy = scrollProxy
    self.reloadContent = reloadContent
    self.itemView = itemView
    self._content = StateObject(wrappedValue: MasonryContent(
      items: items,
      numberOfItemsPerRow: metrics.numberOfColumns
    ))
  }

  var body: some View {
    _ = selection
    return LazyVGrid(columns: columns, spacing: 0) {
      ForEach(content, id: \.self) { cell in
        VStack(spacing: 0) {
          if cell.items.count >= 1 {
            MasonryItemView(item: cell.items[0],
                            selection: $selection,
                            cellSize: cellSize,
                            spacing: metrics.verticalSpacing,
                            height: cell.itemHeights[0],
                            namespace: namespace,
                            content: itemView,
                            requestHeightUpdate: reloadContent)

          }
          if cell.items.count == 2 {
            MasonryItemView(item: cell.items[1],
                            selection: $selection,
                            cellSize: cellSize,
                            spacing: metrics.verticalSpacing,
                            height: cell.itemHeights[1],
                            namespace: namespace,
                            content: itemView,
                            requestHeightUpdate: reloadContent)
          }
        }
        .id(cell.id)
        .offset(y: cellHeight * cell.yOffsetMultiplier)
        .frame(width: cellWidth, height: cellHeight, alignment: .top)
        .onAppear {
          visibleCellIDs.insert(cell.id)
          for item in cell.items {
            content.itemDidAppear(itemID: item.id)
          }
        }
        .onDisappear {
          visibleCellIDs.remove(cell.id)
        }
      }
    }
    .scrollTargetLayout()
    .focusable()
    .focusEffectDisabled()
    .keyboardNavigation(selection: $selection,
                        content: content,
                        numberOfColumns: numberOfColumns,
                        scrollProxy: scrollProxy)
  }

  private var columns: [GridItem] {
    return (0..<numberOfColumns).map { _ in
      GridItem(.fixed(cellWidth),
               spacing: horizontalSpacing,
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
  @State private var selection: Set<Int> = []

  public init() {
    _items = State(initialValue: (0..<10000).map { ExampleItem(index: $0) })
  }

  public var body: some View {
    VStack {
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
        .background(item.color)
        .cornerRadius(5)
        .overlay(
          RoundedRectangle(cornerRadius: 5)
            .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 3)
        )
      }
    }
  }
}

// #Preview {
//   MasonryPreview()
// }
