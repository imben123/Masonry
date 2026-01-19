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
