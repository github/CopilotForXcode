import AppKit
import Logger

extension NSWorkspace {
    public static func getXcodeBundleURL() -> URL? {
        var xcodeBundleURL: URL?
        
        // Get currently running Xcode application URL
        if let xcodeApp = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == "com.apple.dt.Xcode" }) {
            xcodeBundleURL = xcodeApp.bundleURL
        }
        
        // Fallback to standard path if we couldn't get the running instance
        if xcodeBundleURL == nil {
            let standardPath = "/Applications/Xcode.app"
            if FileManager.default.fileExists(atPath: standardPath) {
                xcodeBundleURL = URL(fileURLWithPath: standardPath)
            }
        }
        
        return xcodeBundleURL
    }
    
    public static func openFileInXcode(
        fileURL: URL, 
        completion: ((NSRunningApplication?, Error?) -> Void)? = nil
    ) {
        guard let xcodeBundleURL = Self.getXcodeBundleURL() else {
            if let completion = completion {
                completion(nil, NSError(domain: "The Xcode app is not found.", code: 0))
            }
            return
        }
        
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        configuration.promptsUserIfNeeded = false
        
        Self.shared.open(
            [fileURL],
            withApplicationAt: xcodeBundleURL,
            configuration: configuration
        ) { app, error in
            if let completion = completion {
                completion(app, error)
            } else if let error = error {
                Logger.client.error("Failed to open file \(String(describing: error))")
            }
        }
    }

    public static let accessibilityPreferencesURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    )!
    public static let accessibilityTroubleshootingURL = URL(
        string: "https://github.com/github/CopilotForXcode/blob/main/TROUBLESHOOTING.md#accessibility-permission"
    )!
    public static let extensionServiceAppBundleName = "GitHub Copilot for Xcode Extension.app"

    public static func locateExtensionServiceAppURL(
        bundleURL: URL = Bundle.main.bundleURL,
        bundleIdentifier: String? = Bundle.main.bundleIdentifier,
        runningExtensionBundleURL: @autoclosure () -> URL? = NSWorkspace.shared.runningApplications
            .first { $0.bundleIdentifier?.hasSuffix(".ExtensionService") == true }?.bundleURL,
        fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
    ) -> URL? {
        if bundleIdentifier?.hasSuffix(".ExtensionService") == true
            || bundleURL.lastPathComponent
                .caseInsensitiveCompare(extensionServiceAppBundleName) == .orderedSame
        {
            return bundleURL
        }

        let embeddedURL = bundleURL
            .appendingPathComponent("Contents/Applications")
            .appendingPathComponent(extensionServiceAppBundleName)
        if fileExists(embeddedURL.path) {
            return embeddedURL
        }

        let siblingURL = bundleURL
            .deletingLastPathComponent()
            .appendingPathComponent(extensionServiceAppBundleName)
        if fileExists(siblingURL.path) {
            return siblingURL
        }

        return runningExtensionBundleURL()
    }

    public static func openAccessibilityPreferences() {
        Self.shared.open(accessibilityPreferencesURL)
    }

    public static func openAccessibilityPreferencesAndRevealExtension() {
        let extensionURL = locateExtensionServiceAppURL()
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        Self.shared.open(accessibilityPreferencesURL, configuration: configuration) { _, _ in
            guard let extensionURL else { return }
            DispatchQueue.main.async {
                Self.shared.activateFileViewerSelecting([extensionURL])
            }
        }
    }
}
