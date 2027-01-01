//
//  ProjectActions.swift
//  Treeswift
//
//  What you can do to a project: one list, drawn by its sidebar row's context menu and the Project menu
//

import AppKit
import SwiftUI

@MainActor
struct ProjectActions {
	let configuration: PeripheryConfiguration
	let configManager: ConfigurationManager
	let scanStateManager: ScanStateManager
	@Binding var selectedConfigID: UUID?
	let startScan: (PeripheryConfiguration) -> Void

	var scanState: ScanState {
		scanStateManager.getState(for: configuration.id)
	}

	/// The project on disk, or nil while none is picked or it has moved.
	var projectPath: String? {
		configuration.isProjectMissing ? nil : configuration.project
	}

	/// Removes the project from the sidebar. When it was the selected one, the next one is selected.
	func remove() {
		guard let index = configManager.configurations.firstIndex(where: { $0.id == configuration.id }) else { return }
		configManager.deleteConfiguration(at: index, scanStateManager: scanStateManager)

		guard selectedConfigID == configuration.id else { return }
		let remaining = configManager.configurations
		selectedConfigID = index < remaining.count ? remaining[index].id : remaining.last?.id
	}
}

struct ProjectMenuItems: View {
	let actions: ProjectActions

	var body: some View {
		if actions.scanState.isScanning {
			Button("Stop", systemImage: "stop.fill", action: actions.scanState.stopScan)
		} else {
			Button("Build & Scan", systemImage: "play.fill") {
				actions.startScan(actions.configuration)
			}
			.disabled(actions.projectPath == nil || !actions.configuration.canScan)
		}

		Divider()

		Group {
			Button("Open Project in Xcode", systemImage: "hammer") {
				guard let path = actions.projectPath else { return }
				openFileInEditor(path: path)
			}
			Button("Reveal in Finder", systemImage: "folder") {
				guard let path = actions.projectPath else { return }
				NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
			}
		}
		.disabled(actions.projectPath == nil)

		Button("Copy Path", systemImage: "document.on.document") {
			guard let path = actions.configuration.project else { return }
			TreeCopyFormatter.copyToClipboard(path)
		}
		.disabled(actions.configuration.project == nil)

		Divider()

		Button("Remove from Treeswift", systemImage: "minus.circle", role: .destructive, action: actions.remove)
	}
}

/// The menu bar's Project menu: the selected project's commands.
struct ProjectCommands: Commands {
	@FocusedValue(\.projectActions) private var projectActions

	var body: some Commands {
		CommandMenu("Project") {
			if let projectActions {
				ProjectMenuItems(actions: projectActions)
			} else {
				Button("No Project Selected") {}
					.disabled(true)
			}
		}
	}
}

/// File > Open in Xcode: the selected file or symbol, at its line.
struct OpenSelectionCommand: Commands {
	@FocusedValue(\.selectedSource) private var selectedSource

	var body: some Commands {
		CommandGroup(after: .newItem) {
			OpenInXcodeButton(source: selectedSource)
		}
	}
}

/// "Open in Xcode", wherever a file or symbol offers it.
struct OpenInXcodeButton: View {
	let source: SourcePlace?

	var body: some View {
		Button("Open in Xcode", systemImage: "arrow.right.circle.fill") {
			source?.openInXcode()
		}
		.disabled(source == nil)
	}
}

extension FocusedValues {
	@Entry var projectActions: ProjectActions?
	@Entry var selectedSource: SourcePlace?
}
