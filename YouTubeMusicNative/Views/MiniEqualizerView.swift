import SwiftUI

public struct MiniEqualizerView: View {
    let isPlaying: Bool
    var tintColor: Color = Color(red: 1.0, green: 0.16, blue: 0.28)
    
    public init(isPlaying: Bool, tintColor: Color = Color(red: 1.0, green: 0.16, blue: 0.28)) {
        self.isPlaying = isPlaying
        self.tintColor = tintColor
    }
    
    public var body: some View {
        TimelineView(.animation(minimumInterval: 0.08)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 2) {
                equalizerBar(height: barHeight(t: t, phase: 0.0, base: 12))
                equalizerBar(height: barHeight(t: t, phase: 1.8, base: 15))
                equalizerBar(height: barHeight(t: t, phase: 3.2, base: 10))
                equalizerBar(height: barHeight(t: t, phase: 4.5, base: 14))
            }
            .frame(width: 16, height: 16, alignment: .bottom)
        }
    }
    
    private func equalizerBar(height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
            .fill(tintColor)
            .frame(width: 2.5, height: height)
    }
    
    private func barHeight(t: TimeInterval, phase: Double, base: CGFloat) -> CGFloat {
        guard isPlaying else { return 3.5 }
        let wave = (sin(t * 7.5 + phase) + 1.0) / 2.0
        let minH: CGFloat = 3.5
        let maxH: CGFloat = base
        return minH + CGFloat(wave) * (maxH - minH)
    }
}

