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

	/// None where the row shows something else: a spinner, a count, or nothing.
	var systemImage: String? {
		switch self {
		case .missing: "questionmark.folder"
		case .failed: "exclamationmark.triangle.fill"
		case .clean: "checkmark.circle.fill"
		case .scanning, .notScanned, .findings: nil
		}
	}

	var tint: Color {
		switch self {
		case .failed: .red
		case .clean: .green
		case .missing, .scanning, .notScanned, .findings: .secondary
		}
	}
}

struct ProjectStatusView: View {
	let status: ProjectStatus

	var body: some View {
		switch status {
		case .scanning:
			ProgressView()
				.controlSize(.small)
				.accessibilityLabel(status.title)
		case let .findings(count):
			Text(count, format: .number)
				.monospacedDigit()
				.foregroundStyle(status.tint)
				.accessibilityLabel(status.title)
		case .missing, .failed, .notScanned, .clean:
			if let systemImage = status.systemImage {
				Label(status.title, systemImage: systemImage)
					.labelStyle(.iconOnly)
					.foregroundStyle(status.tint)
			}
		}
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
