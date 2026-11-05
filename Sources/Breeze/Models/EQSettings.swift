import Foundation

// MARK: - EQSettings

/// Persistent user-facing equalizer settings.
///
/// Designed to mirror Spotify's mobile equalizer:
/// six parametric bands at 60 / 150 / 400 / 1 000 / 2 400 / 15 000 Hz plus a
/// preamp slider and a preset selector. Stored as JSON in `UserDefaults` so it
/// round-trips cleanly between launches.
struct EQSettings: Codable, Equatable {
    /// Minimum gain (dB) allowed on any band or on the preamp.
    static let minGainDB: Float = -12

    /// Maximum gain (dB) allowed on any band or on the preamp.
    static let maxGainDB: Float = 12

    /// Whether the equalizer is active.
    var isEnabled: Bool

    /// Preamp gain applied before the band filters, in dB.
    var preampDB: Float

    /// Per-band gains in dB, ordered by ``EQBand/defaultBands``.
    var bandGainsDB: [Float]

    /// Currently applied preset (or `.custom` if the user has edited a band).
    var preset: EQPreset

    /// Whether Spatial 3D Audio (Dolby-style binaural soundstage) is enabled.
    var isSpatialAudioEnabled: Bool

    /// Spatial 3D stereo width expansion factor (0.0 ... 1.0, default 0.6).
    var spatial3DWidth: Float

    /// Whether Hi-Fi Harmonic Enhancer (air band restorer + warm analog low-end) is enabled.
    var isHiFiEnhancerEnabled: Bool

    /// Hi-Fi Harmonic presence factor (0.0 ... 1.0, default 0.5).
    var hiFiPresence: Float

    init(
        isEnabled: Bool = false,
        preampDB: Float = 0,
        bandGainsDB: [Float] = Array(repeating: 0, count: EQBand.defaultBands.count),
        preset: EQPreset = .flat,
        isSpatialAudioEnabled: Bool = true,
        spatial3DWidth: Float = 0.6,
        isHiFiEnhancerEnabled: Bool = true,
        hiFiPresence: Float = 0.5
    ) {
        self.isEnabled = isEnabled
        self.preampDB = preampDB
        self.bandGainsDB = bandGainsDB
        self.preset = preset
        self.isSpatialAudioEnabled = isSpatialAudioEnabled
        self.spatial3DWidth = spatial3DWidth
        self.isHiFiEnhancerEnabled = isHiFiEnhancerEnabled
        self.hiFiPresence = hiFiPresence
    }

    enum CodingKeys: String, CodingKey {
        case isEnabled, preampDB, bandGainsDB, preset
        case isSpatialAudioEnabled, spatial3DWidth, isHiFiEnhancerEnabled, hiFiPresence
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
        self.preampDB = try container.decodeIfPresent(Float.self, forKey: .preampDB) ?? 0
        self.bandGainsDB = try container.decodeIfPresent([Float].self, forKey: .bandGainsDB) ?? Array(repeating: 0, count: EQBand.defaultBands.count)
        self.preset = try container.decodeIfPresent(EQPreset.self, forKey: .preset) ?? .flat
        self.isSpatialAudioEnabled = try container.decodeIfPresent(Bool.self, forKey: .isSpatialAudioEnabled) ?? true
        self.spatial3DWidth = try container.decodeIfPresent(Float.self, forKey: .spatial3DWidth) ?? 0.6
        self.isHiFiEnhancerEnabled = try container.decodeIfPresent(Bool.self, forKey: .isHiFiEnhancerEnabled) ?? true
        self.hiFiPresence = try container.decodeIfPresent(Float.self, forKey: .hiFiPresence) ?? 0.5
    }

    /// A completely flat, disabled equalizer with spatial audio and Hi-Fi enhancer enabled.
    static let flat = EQSettings(
        isEnabled: false,
        preampDB: 0,
        bandGainsDB: Array(repeating: 0, count: EQBand.defaultBands.count),
        preset: .flat,
        isSpatialAudioEnabled: true,
        spatial3DWidth: 0.6,
        isHiFiEnhancerEnabled: true,
        hiFiPresence: 0.5
    )

    /// Clamps all gains to the legal range defined by ``minGainDB``/``maxGainDB``,
    /// and normalises the band-gain array length to ``EQBand/defaultBands``
    /// so settings persisted by an older build (with a different band count)
    /// still load cleanly.
    mutating func clampGains() {
        self.preampDB = Self.clamp(self.preampDB)
        let expected = EQBand.defaultBands.count
        if self.bandGainsDB.count < expected {
            self.bandGainsDB.append(contentsOf: Array(repeating: 0, count: expected - self.bandGainsDB.count))
        } else if self.bandGainsDB.count > expected {
            self.bandGainsDB = Array(self.bandGainsDB.prefix(expected))
        }
        self.bandGainsDB = self.bandGainsDB.map(Self.clamp)
    }

    /// Automatic headroom applied ahead of the biquad chain.
    ///
    /// Balanced so the envelope limiter handles only occasional
    /// transients rather than continuously riding the signal — when the
    /// limiter fires constantly you start hearing its gain reduction as
    /// low-level pumping / raised noise floor. A 0.2 coefficient
    /// reserves enough headroom that normal content sits below the
    /// threshold while presets keep most of their perceptual boost.
    ///
    /// Formula: `-max(0, peak) × 0.2`, where `peak` is the highest net
    /// boost after combining the preamp with the most-boosted band.
    /// Examples:
    ///   flat + +6 dB preamp → trim = −1.2 dB
    ///   peak band +6 dB and preamp +6 dB → trim = −2.4 dB
    ///   peak band +12 dB and preamp −6 dB → trim = −1.2 dB
    var autoTrimDB: Float {
        let peakBandGain = self.bandGainsDB.max() ?? 0
        let peak = self.preampDB + peakBandGain
        return -max(0, peak) * 0.2
    }

    private static func clamp(_ value: Float) -> Float {
        min(max(value, self.minGainDB), self.maxGainDB)
    }
}
