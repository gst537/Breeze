import SwiftUI

public struct ScrubberView: View {
    let currentTime: Double
    let duration: Double
    let onSeek: (Double) -> Void

    @State private var isDragging: Bool = false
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

    public var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Track Background
                    Capsule()
                        .fill(Color.secondary.opacity(0.25))
                        .frame(height: isDragging ? 6 : 4)

                    // Active Progress
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.red, Color.red.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * CGFloat(progressRatio), height: isDragging ? 6 : 4)

                    // Scrubber Thumb
                    if isDragging {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 12, height: 12)
                            .shadow(radius: 2)
                            .offset(x: max(0, min(geometry.size.width * CGFloat(progressRatio) - 6, geometry.size.width - 12)))
                    }
                }
                .frame(height: 12)
                .contentShape(Rectangle())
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
            .frame(height: 12)

            // Time Labels
            HStack {
                Text(formatTime(activeTime))
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .foregroundColor(.secondary)

                Spacer()

                Text(formatTime(duration))
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .foregroundColor(.secondary)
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

