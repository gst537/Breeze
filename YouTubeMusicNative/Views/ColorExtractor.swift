import AppKit
import SwiftUI

public final class ColorExtractor: ObservableObject {
    public static let shared = ColorExtractor()

    @Published public private(set) var primaryColor: Color = Color(red: 0.88, green: 0.08, blue: 0.24) // Crimson default
    @Published public private(set) var secondaryColor: Color = Color(red: 0.35, green: 0.08, blue: 0.65) // Deep violet default

    private var cache: [String: (Color, Color)] = [:]
    private var currentUrlString: String = ""

    private init() {}

    public func extractPalette(from urlString: String) {
        guard !urlString.isEmpty else {
            resetToDefault()
            return
        }

        if urlString == currentUrlString {
            return
        }
        currentUrlString = urlString

        if let cached = cache[urlString] {
            self.primaryColor = cached.0
            self.secondaryColor = cached.1
            return
        }

        guard let url = URL(string: urlString) else { return }

        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            guard let self = self, let data = data, error == nil,
                  let image = NSImage(data: data) else { return }

            let palette = self.analyzeImageColors(image)
            DispatchQueue.main.async {
                guard self.currentUrlString == urlString else { return }
                self.primaryColor = palette.0
                self.secondaryColor = palette.1
                self.cache[urlString] = palette
            }
        }.resume()
    }

    public func resetToDefault() {
        primaryColor = Color(red: 0.88, green: 0.08, blue: 0.24)
        secondaryColor = Color(red: 0.35, green: 0.08, blue: 0.65)
        currentUrlString = ""
    }

    // MARK: - Color Analysis
    private func analyzeImageColors(_ image: NSImage) -> (Color, Color) {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return (Color(red: 0.88, green: 0.08, blue: 0.24), Color(red: 0.35, green: 0.08, blue: 0.65))
        }

        let width = 16
        let height = 16
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        var rawData = [UInt8](repeating: 0, count: width * height * 4)

        guard let context = CGContext(
            data: &rawData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ) else {
            return (Color(red: 0.88, green: 0.08, blue: 0.24), Color(red: 0.35, green: 0.08, blue: 0.65))
        }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var dominantR: Double = 0.88
        var dominantG: Double = 0.08
        var dominantB: Double = 0.24
        var maxScore: Double = -1.0

        var secondaryR: Double = 0.35
        var secondaryG: Double = 0.08
        var secondaryB: Double = 0.65
        var maxSecondaryScore: Double = -1.0

        for i in stride(from: 0, to: rawData.count, by: 4) {
            let r = Double(rawData[i]) / 255.0
            let g = Double(rawData[i + 1]) / 255.0
            let b = Double(rawData[i + 2]) / 255.0

            let maxC = max(r, max(g, b))
            let minC = min(r, min(g, b))
            let delta = maxC - minC
            let saturation = maxC == 0 ? 0 : delta / maxC
            let brightness = maxC

            // Ignore near-black, near-white, or washed-out pixels
            if brightness < 0.15 || brightness > 0.95 || saturation < 0.2 {
                continue
            }

            // Score favors rich saturation and moderate-to-high brightness
            let score = saturation * 1.5 + brightness * 0.8

            if score > maxScore {
                // Demote old dominant to secondary
                secondaryR = dominantR
                secondaryG = dominantG
                secondaryB = dominantB
                maxSecondaryScore = maxScore

                dominantR = r
                dominantG = g
                dominantB = b
                maxScore = score
            } else if score > maxSecondaryScore {
                // Ensure secondary has some color distance from dominant
                let dist = abs(r - dominantR) + abs(g - dominantG) + abs(b - dominantB)
                if dist > 0.35 {
                    secondaryR = r
                    secondaryG = g
                    secondaryB = b
                    maxSecondaryScore = score
                }
            }
        }

        let primary = Color(red: dominantR, green: dominantG, blue: dominantB)
        let secondary = Color(red: secondaryR, green: secondaryG, blue: secondaryB)
        return (primary, secondary)
    }
}

