//
//  MasonryItemView.swift
//  Masonry
//
//  Created by Ben Davis on 20/06/2025.
//

import SwiftUI

struct MasonryItemView<Item: MasonryItem, Content: View>: View {

  let item: Item
  @Binding var isSelected: Bool
  let cellSize: CGSize
  let spacing: CGFloat
  let height: MasonryItemHeight
  let namespace: Namespace.ID
  let content: (Item, MasonryItemHeight, Binding<Bool>) -> Content
  let requestHeightUpdate: () -> Void

  var body: some View {
    VStack(spacing: 0) {
      ZStack {
        EmptyView()
      }
      .frame(width: cellSize.width, height: (cellSize.height * height.heightMultiplier) - spacing)
      .overlay {
        content(item, height, $isSelected)
          .environment(\.requestHeightUpdate, requestHeightUpdate)
      }
      Spacer().frame(height: spacing)
        .overlay { Rectangle().fill().foregroundStyle(Color.yellow) }
    }
    .simultaneousGesture(TapGesture().onEnded({
      isSelected = true
    }))
  }
}
