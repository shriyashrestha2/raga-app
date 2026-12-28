import SwiftUI

/// Shared spacing so every screen breathes the same way.
enum Layout {
    static let screenPadding: CGFloat = 20
    static let cardSpacing: CGFloat = 16
    static let sectionSpacing: CGFloat = 28
    static let cardPadding: CGFloat = 18
}

extension View {
    /// Standard card surface: soft fill and rounded corners, no outline.
    func cardStyle() -> some View {
        background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }
}
