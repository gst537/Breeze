import SwiftUI

// MARK: - BreezeSpotlightHeroView

/// Bespoke Spotlight Hero Banner for Breeze Home.
/// Welcomes the listener with time-aware greetings and seamless mood navigation.
struct BreezeSpotlightHeroView: View {
    let client: any YTMusicClientProtocol
    @Environment(AuthService.self) private var authService
    @Environment(AccountService.self) private var accountService: AccountService?
    @Environment(PlayerService.self) private var playerService

    private let cyanAccent = Color(red: 0.0, green: 0.824, blue: 1.0)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Top badge & greeting
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(self.cyanAccent)
                            .frame(width: 7, height: 7)
                            .shadow(color: self.cyanAccent.opacity(0.8), radius: 4)

                        Text("BREEZE SPOTLIGHT")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(2.0)
                            .foregroundStyle(self.cyanAccent)
                    }

                    Text(self.greetingText)
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.white, .white.opacity(0.85)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }

                Spacer()
            }

            // Integrated Floating Breeze Flow Capsule Bar
            BreezeFlowBar(client: self.client)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.06, green: 0.08, blue: 0.12).opacity(0.80),
                            Color(red: 0.02, green: 0.02, blue: 0.03).opacity(0.95),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            self.cyanAccent.opacity(0.35),
                            Color.white.opacity(0.12),
                            Color.clear,
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.5
                )
        )
        .shadow(color: Color.black.opacity(0.4), radius: 16, x: 0, y: 8)
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let timeGreeting: String
        switch hour {
        case 5..<12: timeGreeting = "Good morning"
        case 12..<17: timeGreeting = "Good afternoon"
        case 17..<22: timeGreeting = "Good evening"
        default: timeGreeting = "Late night vibes"
        }

        if let accountName = self.accountService?.currentAccount?.name, !accountName.isEmpty {
            let firstName = accountName.components(separatedBy: " ").first ?? accountName
            return "\(timeGreeting), \(firstName)"
        }
        return "\(timeGreeting), Welcome to Breeze"
    }
}
