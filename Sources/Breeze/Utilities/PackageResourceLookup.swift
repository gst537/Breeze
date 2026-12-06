import AppKit
import SwiftUI

enum PackageResourceLookup {
    private static let resourceBundleName = "Breeze_Breeze.bundle"
    private static let accentColorName = NSColor.Name("AccentColor")

    static let bundle = Self.candidateBundles.first
    static let localizationBundle = Self.bundle

    /// The brand accent as an AppKit color, for views built with AppKit (e.g. NSTableView cells).
    /// Default is Breeze Aurora Electric Cyan (#00D2FF).
    static let brandAccentNSColor: NSColor = {
        if let color = NSColor(named: accentColorName, bundle: Bundle.main) {
            return color
        }

        for bundle in candidateBundles {
            if let color = NSColor(named: accentColorName, bundle: bundle) {
                return color
            }
        }

        return NSColor(srgbRed: 0.0, green: 0.824, blue: 1.0, alpha: 1.0)
    }()

    static let brandAccent = Color(nsColor: Self.brandAccentNSColor)

    /// Loads a named image from the main app bundle (Assets.car) or package resource bundles.
    static func image(named name: String) -> NSImage? {
        if let image = Bundle.main.image(forResource: name) {
            return image
        }

        for bundle in self.candidateBundles {
            if let image = bundle.image(forResource: name) {
                return image
            }
            // SwiftPM CLI test runs do not compile .xcassets into Assets.car; read the raw PNG fallback.
            if let pngURL = bundle.url(
                forResource: "\(name)@2x",
                withExtension: "png",
                subdirectory: "Assets.xcassets/\(name).imageset"
            ) ?? bundle.url(
                forResource: name,
                withExtension: "png",
                subdirectory: "Assets.xcassets/\(name).imageset"
            ) ?? bundle.resourceURL?.appendingPathComponent("Assets.xcassets/\(name).imageset/\(name)@2x.png")
                ?? bundle.resourceURL?.appendingPathComponent("Assets.xcassets/\(name).imageset/\(name).png"),
                let image = NSImage(contentsOf: pngURL)
            {
                return image
            }
        }

        return nil
    }

    private static let bundleSearchRoots: [Bundle] = {
        var bundles: [Bundle] = [Bundle.main]
        bundles.append(contentsOf: Bundle.allBundles)
        bundles.append(contentsOf: Bundle.allFrameworks)

        var uniqueBundles: [Bundle] = []
        var seenPaths = Set<String>()

        for bundle in bundles {
            guard seenPaths.insert(bundle.bundleURL.path).inserted else { continue }
            uniqueBundles.append(bundle)
        }

        return uniqueBundles
    }()

    private static let candidateBundles: [Bundle] = {
        var bundles: [Bundle] = []
        var seenPaths = Set<String>()

        // 1. Try to find the bundle via current module reference (most reliable)
        // In SwiftPM, targets with resources have a generated Bundle.module.
        // We use a known class from this target to find the right bundle.
        let classBundle = Bundle(for: WebKitManager.self)
        if let moduleBundleURL = classBundle.resourceURL?.appendingPathComponent(Self.resourceBundleName),
           let moduleBundle = Bundle(url: moduleBundleURL)
        {
            bundles.append(moduleBundle)
            seenPaths.insert(moduleBundleURL.path)
        }

        // 2. Standard search roots
        var candidateURLs: [URL] = Self.bundleSearchRoots.flatMap { bundle in
            Self.candidateURLs(for: bundle)
        }
        candidateURLs.append(contentsOf: Self.bundleCandidatesInBuildDirectory())

        for url in candidateURLs {
            guard seenPaths.insert(url.path).inserted else { continue }
            guard let bundle = Bundle(url: url) else { continue }
            bundles.append(bundle)
        }

        return bundles
    }()

    private static func candidateURLs(for bundle: Bundle) -> [URL] {
        [
            bundle.resourceURL?.appendingPathComponent(self.resourceBundleName),
            bundle.bundleURL.appendingPathComponent(self.resourceBundleName),
            bundle.bundleURL.deletingLastPathComponent().appendingPathComponent(self.resourceBundleName),
            bundle.executableURL?.deletingLastPathComponent().appendingPathComponent(self.resourceBundleName),
        ]
        .compactMap(\.self)
    }

    private static func bundleCandidatesInBuildDirectory() -> [URL] {
        let fileManager = FileManager.default
        let buildDirectory = URL(fileURLWithPath: fileManager.currentDirectoryPath, isDirectory: true)
            .appendingPathComponent(".build", isDirectory: true)
        guard let enumerator = fileManager.enumerator(
            at: buildDirectory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var bundleURLs: [URL] = []

        for case let url as URL in enumerator where url.lastPathComponent == Self.resourceBundleName {
            bundleURLs.append(url)
        }

        return bundleURLs
    }
}
