import AppKit
import Foundation

public struct GitHubAsset: Codable, Equatable, Sendable {
    public let name: String
    public let browserDownloadURL: URL

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
    }
}

public struct GitHubRelease: Codable, Equatable, Sendable {
    public let tagName: String
    public let name: String?
    public let body: String?
    public let htmlURL: URL
    public let assets: [GitHubAsset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case name
        case body
        case htmlURL = "html_url"
        case assets
    }
}

public final class GitHubUpdaterService: ObservableObject {
    @Published public var isChecking = false
    @Published public var updateAvailable = false
    @Published public var latestRelease: GitHubRelease?
    @Published public var statusText = "Version \(DockFoldersBuildInfo.version)"

    public let owner: String
    public let repo: String

    public init(
        owner: String = "peytonflanagan2005-create",
        repo: String = "dockfolders-local"
    ) {
        self.owner = owner
        self.repo = repo
    }

    public func checkForUpdates() {
        guard !isChecking else { return }
        guard let url = URL(string: "https://api.github.com/repos/\(owner)/\(repo)/releases/latest") else { return }

        isChecking = true
        statusText = "Checking GitHub Releases..."

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("DockFoldersLocal/\(DockFoldersBuildInfo.version)", forHTTPHeaderField: "User-Agent")
        if let token = UserDefaults.standard.string(forKey: "universal.githubToken"), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.isChecking = false

                if let error {
                    self.statusText = "Update check failed: \(error.localizedDescription)"
                    return
                }
                if let http = response as? HTTPURLResponse, http.statusCode == 404 {
                    self.updateAvailable = false
                    self.statusText = "No accessible release found (404). Publish a Release or add a token if repo is private."
                    return
                }
                guard let data else {
                    self.statusText = "Empty response from GitHub."
                    return
                }

                do {
                    let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
                    self.latestRelease = release
                    if Self.isVersion(release.tagName, newerThan: DockFoldersBuildInfo.version) {
                        self.updateAvailable = true
                        self.statusText = "Update available: \(release.tagName)"
                    } else {
                        self.updateAvailable = false
                        self.statusText = "You are up to date (v\(DockFoldersBuildInfo.version))."
                    }
                } catch {
                    self.statusText = "Failed to parse release info."
                }
            }
        }.resume()
    }

    public func installOrOpenUpdate() {
        guard let release = latestRelease else { return }
        if let asset = release.assets.first(where: { $0.name.hasSuffix(".zip") || $0.name.hasSuffix(".dmg") }) {
            statusText = "Downloading \(asset.name)..."
            URLSession.shared.downloadTask(with: asset.browserDownloadURL) { [weak self] tempURL, _, error in
                DispatchQueue.main.async {
                    guard let self else { return }
                    if let error {
                        self.statusText = "Download failed: \(error.localizedDescription)"
                        return
                    }
                    guard let tempURL else { return }
                    let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!
                    let dest = downloads.appendingPathComponent(asset.name)
                    try? FileManager.default.removeItem(at: dest)
                    do {
                        try FileManager.default.moveItem(at: tempURL, to: dest)
                        self.statusText = "Downloaded to Downloads/\(asset.name)"
                        NSWorkspace.shared.activateFileViewerSelecting([dest])
                    } catch {
                        self.statusText = "Save failed: \(error.localizedDescription)"
                    }
                }
            }.resume()
        } else {
            NSWorkspace.shared.open(release.htmlURL)
        }
    }

    public static func isVersion(_ remote: String, newerThan local: String) -> Bool {
        let parse: (String) -> [Int] = { raw in
            let cleaned = raw.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
            return cleaned.split(separator: ".").compactMap { Int($0) }
        }
        let r = parse(remote)
        let l = parse(local)
        let count = max(r.count, l.count)
        for i in 0..<count {
            let rv = i < r.count ? r[i] : 0
            let lv = i < l.count ? l[i] : 0
            if rv != lv { return rv > lv }
        }
        return false
    }
}
