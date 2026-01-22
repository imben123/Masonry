//
//  MasonryItemView.swift
//  Masonry
//
//  Created by Ben Davis on 20/06/2025.
//

import SwiftUI

struct MasonryItemView<Item: MasonryItem, Content: View>: View {

  let item: Item
  var focusedItem: FocusState<Item.ID?>.Binding
  let cellSize: CGSize
  let spacing: CGFloat
  let height: MasonryItemHeight
  let namespace: Namespace.ID
  let content: (Item, MasonryItemHeight, FocusState<Item.ID?>.Binding) -> Content
  let requestHeightUpdate: () -> Void

  private var isFocusedBinding: Binding<Bool> {
    Binding(
      get: { focusedItem.wrappedValue == item.id },
      set: { newValue in
        if newValue {
          focusedItem.wrappedValue = item.id
        } else if focusedItem.wrappedValue == item.id {
          focusedItem.wrappedValue = nil
        }
      }
    )
  }

  var body: some View {
    VStack(spacing: 0) {
      ZStack {
        EmptyView()
      }
      .frame(width: cellSize.width, height: (cellSize.height * height.heightMultiplier) - spacing)
      .overlay {
        content(item, height, focusedItem)
          .simultaneousGesture(TapGesture().onEnded({
            focusedItem.wrappedValue = item.id
          }))
          .environment(\.requestHeightUpdate, requestHeightUpdate)
      }
      Spacer().frame(height: spacing)
        .overlay { Rectangle().fill().foregroundStyle(Color.yellow) }
    }
  }
}
