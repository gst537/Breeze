import SwiftUI

// MARK: - BreezeSidebarRow

/// A stable Apple-Music-style sidebar row.
///
/// SwiftUI's source-list `NavigationLink` chrome changes when the sidebar list
/// becomes the active control: selected rows switch to the system accent fill
/// and symbols become selected-text colored. Breeze drives detail content from
/// explicit selection state, so use a plain button row with our own selected
/// background and brand-accent symbol instead of relying on `NavigationLink`'s
/// active/inactive source-list styling.
struct BreezeSidebarRow: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false
    private let cyanAccent = Color(red: 0.0, green: 0.824, blue: 1.0)

    var body: some View {
        Button(action: self.action) {
            HStack(spacing: 10) {
                // Leading indicator bar for selected item
                if self.isSelected {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(self.cyanAccent)
                        .frame(width: 3, height: 14)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Spacer()
                        .frame(width: 3)
                }

                Image(systemName: self.systemImage)
                    .font(.system(size: 14, weight: self.isSelected ? .semibold : .regular))
                    .foregroundStyle(self.isSelected ? self.cyanAccent : Color.white.opacity(0.60))
                    .frame(width: 20, alignment: .center)

                Text(self.title)
                    .font(.system(size: 13, weight: self.isSelected ? .semibold : .medium, design: .rounded))
                    .foregroundStyle(self.isSelected ? .white : Color.white.opacity(0.75))
                    .lineLimit(1)

                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets(top: 2, leading: 10, bottom: 2, trailing: 10))
        .listRowBackground(self.selectionBackground)
        .onHover { self.isHovered = $0 }
        .accessibilityAddTraits(self.isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var selectionBackground: some View {
        if self.isSelected {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(self.cyanAccent.opacity(0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(self.cyanAccent.opacity(0.25), lineWidth: 0.5)
                )
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
        } else if self.isHovered {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.05))
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
        }
    }
}

#Preview {
    List {
        BreezeSidebarRow(
            title: "Home",
            systemImage: "house",
            isSelected: true,
            action: {}
        )
        BreezeSidebarRow(
            title: "Search",
            systemImage: "magnifyingglass",
            isSelected: false,
            action: {}
        )
    }
    .listStyle(.sidebar)
    .frame(width: 220)
}
