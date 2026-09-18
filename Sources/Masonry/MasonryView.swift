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

  /// How far past the visible edges the grid is laid out, so items are rendered before they
  /// scroll into view.
  private var overscan: CGFloat { (minItemWidth ?? 200) * 2 }

  @ViewBuilder
  public var body: some View {
    if let width {
      _MasonryView(
        items: items,
        metrics: MasonryViewMetrics(width: width,
                                    minItemWidth: minItemWidth,
                                    maxItemWidth: maxItemWidth,
                                    spacing: spacing),
        selection: $selection,
        scrollProxy: nil,
        reloadContent: { self.itemSizeChangeTrigger = UUID() },
        itemView: itemView
      )
      .frame(width: width)
      .padding(.vertical, -overscan)
      .contentMargins(.vertical, overscan)
    } else {
      GeometryReader { geometry in
        #if os(macOS)
        scrollingBody(width: geometry.size.width - 16)
          // Grow the scroll view past the visible area by the overscan and inset its content
          // back by the same amount, so the lazy grid renders items before they scroll in
          // without moving where they appear.
          .padding(.vertical, -overscan)
          .contentMargins(.vertical, overscan)
        #else
        scrollingBody(width: geometry.size.width - 16)
          // On iOS only the bottom edge is grown, and through the safe area rather than
          // content margins. UIKit positions the scroll indicator and makes room for the
          // navigation bar from the frame's real edges, and a frame pushed up behind the bar
          // throws that off in ways that differ between an iPhone and an iPad column, so the
          // top edge stays put. Below, the room for the home indicator comes from the safe
          // area, and the padding hands that back to UIKit intact.
          .safeAreaPadding(.bottom, overscan)
          .padding(.bottom, -overscan)
        #endif
      }
    }
  }

  @ViewBuilder
  private func scrollingBody(width: CGFloat) -> some View {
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
          scrollProxy: scrollProxy,
          reloadContent: { self.itemSizeChangeTrigger = UUID() },
          itemView: itemView
        )
        // Assert a brand new MasonryView if the number of columns changes
        .id(identifier)
        .padding(.horizontal, 8)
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
  @FocusState private var isFocused: Bool
  @Environment(\.masonryFocused) private var masonryFocused

  let metrics: MasonryViewMetrics
  @Binding var selection: Set<Item.ID>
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
       scrollProxy: ScrollViewProxy?,
       reloadContent: @escaping () -> Void,
       itemView: @escaping (Item, MasonryItemHeight, Bool) -> ItemView) {
    self.metrics = metrics
    self._selection = selection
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
        .offset(y: cellHeight * cell.yOffsetMultiplier)
        .frame(width: cellWidth, height: cellHeight, alignment: .top)
        .onAppear {
          for item in cell.items {
            content.itemDidAppear(itemID: item.id)
          }
        }
      }
    }
    .focusable()
    .focusEffectDisabled()
    .focused($isFocused)
    .onChange(of: masonryFocused?.wrappedValue) {
      if let newValue = masonryFocused?.wrappedValue, newValue != isFocused {
        isFocused = newValue
      }
    }
    .onChange(of: isFocused) {
      if let masonryFocused, masonryFocused.wrappedValue != isFocused {
        masonryFocused.wrappedValue = isFocused
      }
    }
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
