//
//  MasonryItemView.swift
//  Masonry
//
//  Created by Ben Davis on 20/06/2025.
//

import SwiftUI

struct MasonryItemView<Item: MasonryItem, Content: View>: View {

  let item: Item
  @Binding var selection: Set<Item.ID>
  let cellSize: CGSize
  let spacing: CGFloat
  let height: MasonryItemHeight
  let namespace: Namespace.ID
  let content: (Item, MasonryItemHeight, Bool) -> Content
  let requestHeightUpdate: () -> Void

  private var isSelected: Bool {
    selection.contains(item.id)
  }

  var body: some View {
    VStack(spacing: 0) {
      ZStack {
        EmptyView()
      }
      .frame(width: cellSize.width, height: (cellSize.height * height.heightMultiplier) - spacing)
      .overlay {
        content(item, height, isSelected)
          .simultaneousGesture(TapGesture().onEnded({
            selection = [item.id]
          }))
          .environment(\.requestHeightUpdate, requestHeightUpdate)
      }
      .id(item.id)
      Spacer().frame(height: spacing)
        .overlay { Rectangle().fill().foregroundStyle(Color.yellow) }
    }
  }
}
