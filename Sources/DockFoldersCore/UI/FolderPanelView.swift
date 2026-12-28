import AppKit
import SwiftUI

public struct FolderPanelView: View {
    public let folder: DockFolder
    public let onOpenItem: (FolderItem) -> Void
    public let onOpenInFinder: () -> Void
    public let onClose: () -> Void

    public init(
        folder: DockFolder,
        onOpenItem: @escaping (FolderItem) -> Void,
        onOpenInFinder: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.folder = folder
        self.onOpenItem = onOpenItem
        self.onOpenInFinder = onOpenInFinder
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(folder.name)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                Button(action: onOpenInFinder) {
                    Image(systemName: "folder")
                }
                .buttonStyle(.plain)
                .help("Show Placeholder in Finder")

                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)

            Divider()

            let items = folder.sortedApps()
            if items.isEmpty {
                Spacer()
                Text("No items in this folder")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
                Spacer()
            } else if folder.settings.expandedLayoutStyle == .list {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(items) { item in
                            Button {
                                onOpenItem(item)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(nsImage: FolderIconRenderer.resolveItemIcon(for: item, size: 28))
                                        .resizable()
                                        .frame(width: 28, height: 28)
                                    Text(item.displayName)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 6)
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 10)], spacing: 12) {
                        ForEach(items) { item in
                            Button {
                                onOpenItem(item)
                            } label: {
                                VStack(spacing: 6) {
                                    Image(nsImage: FolderIconRenderer.resolveItemIcon(for: item, size: 48))
                                        .resizable()
                                        .frame(width: 48, height: 48)
                                    Text(item.displayName)
                                        .font(.caption)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(6)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                }
            }
        }
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    Color(nsColor: folder.settings.expandedStrokeColor.nsColor),
                    lineWidth: folder.settings.expandedhasStroke ? folder.settings.expandedStrokeWidth : 0
                )
        )
    }
}
