import SwiftUI

/// Shared bottom area for the sidebar: user profile section.
struct SidebarFooterView: View {
    var body: some View {
        VStack(spacing: 0) {
            Divider()
                .opacity(0.3)

            SidebarProfileView()
                .padding(.bottom, 8)
        }
    }
}

#Preview {
    SidebarFooterView()
        .frame(width: 220)
}
