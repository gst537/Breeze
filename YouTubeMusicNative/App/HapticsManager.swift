import AppKit

public final class HapticsManager {
    public static let shared = HapticsManager()
    
    private let performer = NSHapticFeedbackManager.defaultPerformer
    
    private init() {}
    
    public func playPause() {
        performer.perform(.generic, performanceTime: .now)
    }
    
    public func trackSkip() {
        performer.perform(.alignment, performanceTime: .now)
    }
    
    public func seekScrub() {
        performer.perform(.levelChange, performanceTime: .now)
    }
    
    public func buttonClick() {
        performer.perform(.generic, performanceTime: .now)
    }
}

