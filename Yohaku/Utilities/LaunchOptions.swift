import Foundation

/// Switches the UI tests pass at launch. Always off in a distribution build.
enum LaunchOptions {
    static let isScreenshotMode = contains("-ScreenshotMode")
    static let isReflectionPreview = contains("-ReflectionPreview")

    private static func contains(_ argument: String) -> Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains(argument)
        #else
        false
        #endif
    }
}
