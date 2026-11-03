import SwiftUI

public struct ArtworkImageView: View {
    let urlString: String
    let size: CGFloat
    let showAmbientGlow: Bool

    public init(urlString: String, size: CGFloat = 80, showAmbientGlow: Bool = true) {
        self.urlString = urlString
        self.size = size
        self.showAmbientGlow = showAmbientGlow
    }

    public var body: some View {
        ZStack {
            if let url = URL(string: urlString), !urlString.isEmpty {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        placeholderView
                            .overlay(ProgressView().scaleEffect(0.6).tint(.white.opacity(0.8)))
                    case .success(let image):
                        ZStack {
                            // Ambient glow layer behind the artwork
                            if showAmbientGlow {
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: size * 0.92, height: size * 0.92)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .blur(radius: 12)
                                    .opacity(0.48)
                                    .offset(y: 4)
                            }

                            // Crisp foreground artwork
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: size, height: size)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    // Specular inner stroke for physical glass sheen
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(
                                            LinearGradient(
                                                colors: [
                                                    Color.white.opacity(0.24),
                                                    Color.white.opacity(0.04),
                                                    Color.black.opacity(0.3)
                                                ],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1
                                        )
                                )
                                .shadow(color: Color.black.opacity(0.35), radius: 10, x: 0, y: 5)
                        }
                    case .failure:
                        placeholderView
                    @unknown default:
                        placeholderView
                    }
                }
            } else {
                placeholderView
            }
        }
        .frame(width: size, height: size)
    }

    private var placeholderView: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.18, green: 0.18, blue: 0.22),
                        Color(red: 0.08, green: 0.08, blue: 0.10)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "music.note")
                    .font(.system(size: size * 0.36, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.white.opacity(0.4), Color.white.opacity(0.15)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.25), radius: 6, x: 0, y: 3)
    }
}
