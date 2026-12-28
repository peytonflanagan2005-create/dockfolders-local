import AppKit
import Foundation

public struct InstantSet: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let categoryDescription: String
    public let items: [FolderItem]
}

public enum InstantScanner {
    public static func scanInstalledInstants() -> [InstantSet] {
        let roots = ["/Applications", "/System/Applications", "/System/Applications/Utilities"]
        var buckets: [String: [FolderItem]] = [:]

        let fm = FileManager.default
        for root in roots {
            guard let entries = try? fm.contentsOfDirectory(atPath: root) else { continue }
            for entry in entries where entry.hasSuffix(".app") {
                let appPath = (root as NSString).appendingPathComponent(entry)
                let bundle = Bundle(path: appPath)
                let bundleID = bundle?.bundleIdentifier
                let displayName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? (entry as NSString).deletingPathExtension
                let category = (bundle?.object(forInfoDictionaryKey: "LSApplicationCategoryType") as? String) ?? "other"

                let groupName = friendlyCategoryName(for: category, path: appPath)
                let item = FolderItem(
                    bundleIdentifier: bundleID,
                    displayName: displayName,
                    appPath: appPath,
                    isApplication: true
                )
                buckets[groupName, default: []].append(item)
            }
        }

        return buckets
            .filter { !$0.value.isEmpty }
            .sorted { $0.key < $1.key }
            .map { key, items in
                let sorted = items.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
                return InstantSet(id: key, title: key, categoryDescription: "\(sorted.count) apps", items: sorted)
            }
    }

    private static func friendlyCategoryName(for rawCategory: String, path: String) -> String {
        if path.contains("/Utilities/") || rawCategory.contains("utilities") {
            return "Utilities"
        }
        if rawCategory.contains("developer-tools") {
            return "Developer Tools"
        }
        if rawCategory.contains("productivity") || rawCategory.contains("business") {
            return "Productivity"
        }
        if rawCategory.contains("graphics-design") || rawCategory.contains("photography") || rawCategory.contains("video") || rawCategory.contains("music") {
            return "Creative & Media"
        }
        if rawCategory.contains("social-networking") {
            return "Communication"
        }
        return "Apps"
    }
}
