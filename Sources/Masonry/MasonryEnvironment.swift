//
//  MasonryEnvironment.swift
//  Masonry
//
//  Created by Ben Davis on 20/06/2025.
//

import SwiftUI

private struct RequestHeightUpdateKey: EnvironmentKey {
  static let defaultValue: () -> Void = {}
}

public extension EnvironmentValues {
  var requestHeightUpdate: () -> Void {
    get { self[RequestHeightUpdateKey.self] }
    set { self[RequestHeightUpdateKey.self] = newValue }
  }
}

private struct MasonryFocusState: EnvironmentKey {
  static let defaultValue: Binding<Bool>? = nil
}

extension EnvironmentValues {
  var masonryFocused: Binding<Bool>? {
    get { self[MasonryFocusState.self] }
    set { self[MasonryFocusState.self] = newValue }
  }
}

public extension View {
  func masonryFocused(_ value: Binding<Bool>) -> some View {
    self.environment(\.masonryFocused, value)
  }
}
