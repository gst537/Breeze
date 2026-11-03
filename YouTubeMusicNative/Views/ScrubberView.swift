import SwiftUI

public struct ScrubberView: View {
    let currentTime: Double
    let duration: Double
    let onSeek: (Double) -> Void

    @State private var isDragging: Bool = false
    @State private var isHovering: Bool = false
    @State private var dragValue: Double = 0

    public init(currentTime: Double, duration: Double, onSeek: @escaping (Double) -> Void) {
        self.currentTime = currentTime
        self.duration = duration
        self.onSeek = onSeek
    }

    private var activeTime: Double {
        isDragging ? dragValue : currentTime
    }

    private var progressRatio: Double {
        guard duration > 0 else { return 0 }
        return min(max(activeTime / duration, 0), 1)
    }

    private var trackHeight: CGFloat {
        (isDragging || isHovering) ? 5.5 : 3.5
    }

    public var body: some View {
        VStack(spacing: 5) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Inactive Background Track
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.12))
                        .frame(height: trackHeight)

                    // Active Progress Track
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.15, blue: 0.25),
                                    Color(red: 0.95, green: 0.05, blue: 0.18)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, geometry.size.width * CGFloat(progressRatio)), height: trackHeight)
                        .shadow(
                            color: Color.red.opacity(isHovering || isDragging ? 0.45 : 0.2),
                            radius: isHovering || isDragging ? 5 : 2,
                            x: 0,
                            y: 0
                        )

                    // Scrubber Thumb Indicator
                    if isHovering || isDragging {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 11, height: 11)
                            .shadow(color: Color.black.opacity(0.35), radius: 3, x: 0, y: 1.5)
                            .shadow(color: Color.red.opacity(0.4), radius: 4, x: 0, y: 0)
                            .offset(x: max(0, min(geometry.size.width * CGFloat(progressRatio) - 5.5, geometry.size.width - 11)))
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(height: 14)
                .contentShape(Rectangle())
                .animation(.spring(response: 0.25, dampingFraction: 0.75), value: trackHeight)
                .animation(.easeInOut(duration: 0.15), value: isHovering)
                .onHover { hovering in
                    isHovering = hovering
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            isDragging = true
                            let progress = max(0, min(gesture.location.x / geometry.size.width, 1.0))
                            dragValue = progress * duration
                        }
                        .onEnded { _ in
                            isDragging = false
                            onSeek(dragValue)
                        }
                )
            }
            .frame(height: 14)

            // Monospaced Tabular Time Labels (Prevents digit jitter)
            HStack {
                Text(formatTime(activeTime))
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.55))

                Spacer()

                Text(formatTime(duration))
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.40))
            }
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard !seconds.isNaN && seconds.isFinite && seconds > 0 else { return "0:00" }
        let totalSeconds = Int(seconds)
        let mins = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
