//
//  View+PlatformHelpers.swift
//  iOS_PsychoPy
//

import SwiftUI

extension View {
    /// `.navigationBarTitleDisplayMode(.inline)` is only available on iOS/visionOS;
    /// this applies it where supported and is a no-op elsewhere (e.g. macOS).
    @ViewBuilder
    func inlineNavigationTitleIfAvailable() -> some View {
        #if os(iOS) || os(visionOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }
}
