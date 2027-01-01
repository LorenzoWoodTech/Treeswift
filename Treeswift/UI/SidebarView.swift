//
//  SidebarView.swift
//  Treeswift
//
//  Sidebar navigation for configuration list
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct SidebarView: View {
	var configManager: ConfigurationManager
	var scanStateManager: ScanStateManager
	@Binding var selectedConfigID: UUID?
	let onStartScan: (PeripheryConfiguration) -> Void
	@State private var isSidebarDropTargeted = false

	var body: some View {
		VStack(spacing: 0) {
			List(selection: $selectedConfigID) {
				ForEach(configManager.configurations) { config in
					NavigationLink(value: config.id) {
						let status = ProjectStatus(config, scanState: scanStateManager.getState(for: config.id))
						HStack(spacing: 8) {
							ConfigurationIconView(config: config)
							Text(config.displayName)
								.foregroundStyle(status == .missing ? .secondary : .primary)
							Spacer()
							ProjectStatusView(status: status)
						}
						.help(tooltip(for: config, status: status))
					}
					.contextMenu {
						ProjectMenuItems(actions: actions(for: config))
					}
				}
				.onMove(perform: moveConfigurations)
			}
			.background(
				isSidebarDropTargeted ? Color.accentColor.opacity(0.1) : Color.clear
			)
			.overlay {
				Rectangle()
					.stroke(isSidebarDropTargeted ? Color.accentColor : Color.clear, lineWidth: 2)
					.padding(2)
			}
			.onDrop(of: [.fileURL], isTargeted: $isSidebarDropTargeted) { providers in
				handleSidebarDrop(providers: providers)
			}

			// +/- buttons at bottom of sidebar
			HStack(spacing: 0) {
				Button(action: addConfiguration) {
					Image(systemName: "plus")
						.frame(width: 20, height: 20)
						.contentShape(.rect)
				}
				.buttonStyle(.borderless)
				.padding(.leading, 8)

				Button(action: removeSelectedConfiguration) {
					Image(systemName: "minus")
						.frame(width: 20, height: 20)
						.contentShape(.rect)
				}
				.buttonStyle(.borderless)
				.disabled(selectedConfigID == nil)

				Spacer()
			}
			.frame(height: 22)
			.background(.background)
		}
	}

	// MARK: - Actions

	private func addConfiguration() {
		let newConfig = PeripheryConfiguration(
			name: "New Configuration",
			project: nil,
			schemes: []
		)
		configManager.addConfiguration(newConfig)
		selectedConfigID = newConfig.id
	}

	private func removeSelectedConfiguration() {
		guard let config = configManager.configurations.first(where: { $0.id == selectedConfigID }) else { return }
		actions(for: config).remove()
	}

	private func moveConfigurations(from source: IndexSet, to destination: Int) {
		configManager.moveConfiguration(from: source, to: destination)
	}

	private func handleSidebarDrop(providers: [NSItemProvider]) -> Bool {
		guard let provider = providers.first else { return false }

		// NOTE: NSItemProvider.loadItem(forTypeIdentifier:) is the legacy callback API.
		// The modern replacement would be NSItemProvider.loadTransferable(type:) or
		// loadObject(ofClass:). However, neither cleanly handles the file URL → URL
		// conversion with proper sandbox security-scoped bookmark support on macOS.
		// The Task { @MainActor in } wrapping correctly bridges back to the main actor.
		// This is a known antipattern (Task created from non-@MainActor context) but
		// is safe here because we only mutate @MainActor state inside the Task block.
		provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
			guard let data = item as? Data,
			      let url = URL(dataRepresentation: data, relativeTo: nil) else {
				return
			}

			Task { @MainActor in
				guard let resolved = ProjectURLResolver.resolve(from: url) else { return }

				let projectName = resolved.projectType == .xcode
					? resolved.url.deletingPathExtension().lastPathComponent
					: resolved.url.deletingLastPathComponent().lastPathComponent

				let newConfig = PeripheryConfiguration(
					name: projectName,
					projectType: resolved.projectType,
					project: resolved.url.path,
					schemes: []
				)
				configManager.addConfiguration(newConfig)
				selectedConfigID = newConfig.id
			}
		}

		return true
	}

	// MARK: - Helpers

	private func actions(for config: PeripheryConfiguration) -> ProjectActions {
		ProjectActions(
			configuration: config,
			configManager: configManager,
			scanStateManager: scanStateManager,
			selectedConfigID: $selectedConfigID,
			startScan: onStartScan
		)
	}

	/// Where the project is, then how it stands.
	private func tooltip(for config: PeripheryConfiguration, status: ProjectStatus) -> String {
		guard let projectPath = config.project else { return status.title }
		return "\((projectPath as NSString).abbreviatingWithTildeInPath)\n\(status.title)"
	}
}

#Preview {
	@Previewable @State var selectedID: UUID?
	NavigationSplitView {
		SidebarView(
			configManager: ConfigurationManager(),
			scanStateManager: ScanStateManager(),
			selectedConfigID: $selectedID,
			onStartScan: { _ in }
		)
	} detail: {
		Text("Detail")
	}
}
