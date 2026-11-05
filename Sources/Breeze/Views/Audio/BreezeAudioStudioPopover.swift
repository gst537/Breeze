import SwiftUI

// MARK: - BreezeAudioStudioPopover

/// Floating glassmorphic popover providing instant control over Spatial 3D Audio,
/// Hi-Fi Harmonic Enhancement, and multi-band Equalizer presets.
struct BreezeAudioStudioPopover: View {
    @State private var equalizerService = EqualizerService.shared
    @State private var isEQExpanded: Bool = false

    private let cyanAccent = Color(red: 0.0, green: 0.824, blue: 1.0)
    private let amberAccent = Color(red: 1.0, green: 0.72, blue: 0.2)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            self.headerSection
            Divider().overlay(Color.white.opacity(0.10))
            self.spatialAudioSection
            self.hiFiSection
            self.equalizerSection
        }
        .padding(14)
        .frame(width: 320)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(white: 0.08).opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
        )
    }

    // MARK: - Sections

    private var headerSection: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "headphones")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(self.cyanAccent)
                Text("Audio Studio")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
            }

            Spacer()

            HStack(spacing: 5) {
                Circle()
                    .fill(self.statusColor)
                    .frame(width: 6, height: 6)
                Text(self.statusText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .padding(.bottom, 2)
    }

    private var spatialAudioSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Spatial 3D Audio")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                    Text("Dolby-style binaural soundstage")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Toggle("", isOn: self.spatialAudioToggleBinding)
                    .toggleStyle(.switch)
                    .tint(self.cyanAccent)
                    .controlSize(.small)
            }

            if self.equalizerService.settings.isSpatialAudioEnabled {
                HStack(spacing: 8) {
                    Text("3D Width")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(width: 55, alignment: .leading)

                    Slider(value: self.spatialWidthBinding, in: 0.1...1.0)
                        .tint(self.cyanAccent)
                        .controlSize(.mini)

                    Text(self.spatialWidthPercentText)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.75))
                        .frame(width: 38, alignment: .trailing)
                }
                .padding(.top, 2)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
    }

    private var hiFiSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hi-Fi Harmonic Enhancer")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                    Text("Restores high-end air & analog bass")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Toggle("", isOn: self.hiFiToggleBinding)
                    .toggleStyle(.switch)
                    .tint(self.amberAccent)
                    .controlSize(.small)
            }

            if self.equalizerService.settings.isHiFiEnhancerEnabled {
                HStack(spacing: 8) {
                    Text("Presence")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(width: 55, alignment: .leading)

                    Slider(value: self.hiFiPresenceBinding, in: 0.1...1.0)
                        .tint(self.amberAccent)
                        .controlSize(.mini)

                    Text(self.hiFiPresencePercentText)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.75))
                        .frame(width: 38, alignment: .trailing)
                }
                .padding(.top, 2)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
    }

    private var equalizerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Equalizer")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                    Text("Frequency curve & acoustic shaping")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Toggle("", isOn: self.eqToggleBinding)
                    .toggleStyle(.switch)
                    .tint(.white)
                    .controlSize(.small)
            }

            if self.equalizerService.settings.isEnabled {
                HStack {
                    Text("Preset")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))

                    Spacer()

                    Picker("", selection: self.presetBinding) {
                        ForEach(EQPreset.pickerOrder) { preset in
                            Text(preset.displayName).tag(preset)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .tint(self.cyanAccent)
                    .controlSize(.small)
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        self.isEQExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(self.isEQExpanded ? "Hide Band Sliders" : "Show Band Sliders")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(self.cyanAccent)
                        Image(systemName: self.isEQExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(self.cyanAccent)
                    }
                }
                .buttonStyle(.plain)
                .padding(.top, 2)

                if self.isEQExpanded {
                    VStack(spacing: 8) {
                        ForEach(0..<EQBand.defaultBands.count, id: \.self) { index in
                            self.bandSliderRow(index: index)
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
    }

    private func bandSliderRow(index: Int) -> some View {
        let band = EQBand.defaultBands[index]
        let gain = self.equalizerService.settings.bandGainsDB.indices.contains(index)
            ? self.equalizerService.settings.bandGainsDB[index]
            : 0

        let sliderBinding = Binding<Double>(
            get: { Double(gain) },
            set: { self.equalizerService.setGain(forBandAt: index, to: Float($0)) }
        )

        return HStack(spacing: 8) {
            Text(band.displayLabel)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 45, alignment: .leading)

            Slider(
                value: sliderBinding,
                in: Double(EQSettings.minGainDB)...Double(EQSettings.maxGainDB)
            )
            .tint(.white.opacity(0.85))
            .controlSize(.mini)

            Text(String(format: "%+.1f dB", gain))
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white.opacity(0.6))
                .frame(width: 48, alignment: .trailing)
        }
    }

    // MARK: - Bindings & Helpers

    private var spatialAudioToggleBinding: Binding<Bool> {
        Binding(
            get: { self.equalizerService.settings.isSpatialAudioEnabled },
            set: {
                self.equalizerService.settings.isSpatialAudioEnabled = $0
                HapticService.perform(.toggle)
            }
        )
    }

    private var spatialWidthBinding: Binding<Double> {
        Binding(
            get: { Double(self.equalizerService.settings.spatial3DWidth) },
            set: { self.equalizerService.settings.spatial3DWidth = Float($0) }
        )
    }

    private var hiFiToggleBinding: Binding<Bool> {
        Binding(
            get: { self.equalizerService.settings.isHiFiEnhancerEnabled },
            set: {
                self.equalizerService.settings.isHiFiEnhancerEnabled = $0
                HapticService.perform(.toggle)
            }
        )
    }

    private var hiFiPresenceBinding: Binding<Double> {
        Binding(
            get: { Double(self.equalizerService.settings.hiFiPresence) },
            set: { self.equalizerService.settings.hiFiPresence = Float($0) }
        )
    }

    private var eqToggleBinding: Binding<Bool> {
        Binding(
            get: { self.equalizerService.settings.isEnabled },
            set: {
                self.equalizerService.settings.isEnabled = $0
                HapticService.perform(.toggle)
            }
        )
    }

    private var presetBinding: Binding<EQPreset> {
        Binding(
            get: { self.equalizerService.settings.preset },
            set: { self.equalizerService.apply(preset: $0) }
        )
    }

    private var statusColor: Color {
        switch self.equalizerService.status {
        case .active: .green
        case .standby: .orange
        case .permissionNeeded, .error: .red
        case .off: .gray.opacity(0.5)
        }
    }

    private var statusText: String {
        switch self.equalizerService.status {
        case .active: "Active"
        case .standby: "Standby"
        case .permissionNeeded: "Permission"
        case .error: "Error"
        case .off: "Off"
        }
    }

    private var spatialWidthPercentText: String {
        "\(Int(self.equalizerService.settings.spatial3DWidth * 100))%"
    }

    private var hiFiPresencePercentText: String {
        "\(Int(self.equalizerService.settings.hiFiPresence * 100))%"
    }
}
