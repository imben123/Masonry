//
//  MasonryCellView.swift
//  Masonry
//
//  Created by Ben Davis on 20/06/2025.
//

import SwiftUI

struct MasonryCellView<Item: MasonryItem & Sendable, Content: View>: View {

  let item: Item
  let cellSize: CGFloat
  let height: MasonryItemHeight
  let namespace: Namespace.ID
  let content: (Item, MasonryItemHeight) -> Content

  var body: some View {
    ZStack {
      EmptyView()
    }
    .frame(width: cellSize, height: cellSize * height.heightMultiplier)
    .overlay { content(item, height) }
//    .matchedGeometryEffect(id: item.id, in: namespace)
    .overlay { Rectangle().stroke().foregroundStyle(Color.green) }
//    .padding(.bottom, itemSpacing)
  }
}
