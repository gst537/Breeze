import SwiftUI
import Testing
@testable import Breeze

@MainActor
@Suite(.tags(.model))
struct BreezeSidebarRowTests {
    @Test("BreezeSidebarRow constructs selected and unselected rows")
    func constructsSelectedAndUnselectedRows() {
        let selected = BreezeSidebarRow(
            title: "Home",
            systemImage: "house",
            isSelected: true,
            action: {}
        )
        let unselected = BreezeSidebarRow(
            title: "Search",
            systemImage: "magnifyingglass",
            isSelected: false,
            action: {}
        )

        #expect(String(describing: selected).isEmpty == false)
        #expect(String(describing: unselected).isEmpty == false)
    }
}
