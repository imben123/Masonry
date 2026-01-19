//
//  MasonryItemView.swift
//  Masonry
//
//  Created by Ben Davis on 20/06/2025.
//

import SwiftUI

struct MasonryItemView<Item: MasonryItem, Content: View>: View {

  let item: Item
  let isSelected: Bool
  let cellSize: CGSize
  let spacing: CGFloat
  let height: MasonryItemHeight
  let namespace: Namespace.ID
  let content: (Item, MasonryItemHeight, Bool) -> Content
  let requestHeightUpdate: () -> Void

  var body: some View {
    VStack(spacing: 0) {
      ZStack {
        EmptyView()
      }
      .frame(width: cellSize.width, height: (cellSize.height * height.heightMultiplier) - spacing)
      .overlay {
        content(item, height, isSelected)
          .environment(\.requestHeightUpdate, requestHeightUpdate)
      }
      Spacer().frame(height: spacing)
        .overlay { Rectangle().fill().foregroundStyle(Color.yellow) }
    }
//    .matchedGeometryEffect(id: item.id, in: namespace)
//    .overlay { Rectangle().stroke().foregroundStyle(Color.green) }
//    .padding(.bottom, itemSpacing)
  }
}
