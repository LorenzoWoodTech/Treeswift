//
//  CLIScanRunner.swift
//  Treeswift
//
//  Executes CLI operations (list configurations, run scans) in headless mode
//

import AppKit
import Foundation

@MainActor
final class CLIScanRunner {
	private let configManager = ConfigurationManager()

	/**
	 Lists all saved configurations to stdout

	 Prints one configuration name per line. Only shows configurations with valid project paths,
	 using the same display names as the GUI (derived from project path).
	 */
	func listConfigurations() {
		for config in configManager.configurations {
			// Skip configurations without a project path (incomplete/new configurations)
			guard config.project != nil else { continue }
			print(config.displayName)
		}
	}

	/**
	 Executes a scan for the specified configuration and waits for completion

	 Outputs progress to stderr and results to console (if configuration's shouldLogToConsole is enabled)
	 Throws CLIScanError if configuration not found or scan fails
	 */
	// MARK: - Private Helpers
}
