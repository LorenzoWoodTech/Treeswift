//
//  ProjectStatus.swift
//  Treeswift
//
//  How a project stands, as its sidebar row shows it
//

import SwiftUI

enum ProjectStatus: Equatable {
	case missing
	case scanning(String)
	case failed
	case notScanned
	case clean
	case findings(Int)

	@MainActor
	init(_ configuration: PeripheryConfiguration, scanState: ScanState) {
		if scanState.isScanning {
			self = .scanning(scanState.scanStatus)
		} else if configuration.isProjectMissing {
			self = .missing
		} else if scanState.errorMessage != nil {
			self = .failed
		} else if !scanState.hasResultsToDisplay {
			self = .notScanned
		} else if scanState.scanResults.isEmpty {
			self = .clean
		} else {
			self = .findings(scanState.scanResults.count)
		}
	}

	var title: String {
		switch self {
		case .missing: "Project file not found"
		case let .scanning(step): step
		case .failed: "The last scan failed"
		case .notScanned: "Not scanned yet"
		case .clean: "No issues"
		case let .findings(count): "\(count.formatted()) \(count == 1 ? "issue" : "issues")"
		}
	}
}

struct ProjectStatusView: View {
	let status: ProjectStatus

	var body: some View {
		switch status {
		case .missing:
			icon("questionmark.folder", .secondary)
		case .scanning:
			ProgressView()
				.controlSize(.small)
				.accessibilityLabel(status.title)
		case .failed:
			icon("exclamationmark.triangle.fill", .red)
		case .notScanned:
			EmptyView()
		case .clean:
			icon("checkmark.circle.fill", .green)
		case let .findings(count):
			Text(count, format: .number)
				.monospacedDigit()
				.foregroundStyle(.secondary)
				.accessibilityLabel(status.title)
		}
	}

	private func icon(_ systemImage: String, _ style: some ShapeStyle) -> some View {
		Label(status.title, systemImage: systemImage)
			.labelStyle(.iconOnly)
			.foregroundStyle(style)
	}
}

#Preview {
	List {
		ForEach(
			[ProjectStatus.scanning("Indexing…"), .failed, .missing, .notScanned, .clean, .findings(3168)],
			id: \.title
		) { status in
			HStack {
				Text(status.title)
				Spacer()
				ProjectStatusView(status: status)
			}
		}
	}
	.frame(width: 260)
}
