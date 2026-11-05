import SwiftUI

// MARK: - BreezeSpotlightHeroView

/// Quiet luxury hero banner for Breeze Home.
/// Presents a calm, deliberate musical atmosphere with instant flow navigation.
struct BreezeSpotlightHeroView: View {
    let client: any YTMusicClientProtocol
    @Environment(AuthService.self) private var authService
    @Environment(AccountService.self) private var accountService: AccountService?
    @Environment(PlayerService.self) private var playerService

    private let cyanAccent = Color(red: 0.0, green: 0.824, blue: 1.0)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Calm headline & subtitle
            VStack(alignment: .leading, spacing: 2) {
                Text("Your Flow")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(self.cyanAccent.opacity(0.85))

                Text(self.greetingText)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
            }

            // Integrated Quiet Flow Selector
            BreezeFlowBar(client: self.client)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(white: 0.06).opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
        )
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let timeGreeting: String
        switch hour {
        case 5..<12: timeGreeting = "Good morning"
        case 12..<17: timeGreeting = "Good afternoon"
        case 17..<22: timeGreeting = "Good evening"
        default: timeGreeting = "Late night listening"
        }

        if let accountName = self.accountService?.currentAccount?.name, !accountName.isEmpty {
            let firstName = accountName.components(separatedBy: " ").first ?? accountName
            return "\(timeGreeting), \(firstName)"
        }
        return "\(timeGreeting)"
    }
}
