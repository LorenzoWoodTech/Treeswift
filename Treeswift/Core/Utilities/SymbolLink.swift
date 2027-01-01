//
//  SymbolLink.swift
//  Treeswift
//
//  treeswift://show?path=<absolute path>&name=<symbol>: another app's way to a file or symbol in a scan
//

import Foundation

struct SymbolLink: Equatable {
	let path: String
	/// None shows the file.
	let name: String?

	init?(_ url: URL) {
		guard url.scheme?.lowercased() == "treeswift", url.host()?.lowercased() == "show",
		      let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
		      let path = items.first(where: { $0.name == "path" })?.value, path.hasPrefix("/") else { return nil }
		self.path = path
		name = items.first { $0.name == "name" }?.value
	}

	/// Whether `configuration`'s project folder holds the file.
	func isIn(_ configuration: PeripheryConfiguration) -> Bool {
		guard let root = projectRootPath(from: configuration.project) else { return false }
		return path.hasPrefix(root + "/")
	}

	/// Where the scan shows it: the symbol in the first tree that has it, else its file among the issues.
	@MainActor
	func result(in scanState: ScanState) -> SearchMatchEngine.SearchResult? {
		if let name {
			let trees: [(ResultsTab, CategoriesNode?)] = [
				(.tree, scanState.treeSection),
				(.shared, scanState.sharedSection),
				(.viewExtensions, scanState.viewExtensionsSection)
			]
			for (tab, section) in trees {
				let found = SearchMatchEngine.searchCategoriesNodes(
					name, in: section, tab: tab, expandedIDs: [], visibleOnly: false
				)
				// A declaration's node names its file: "<kind>-<name>-<path>:<line>".
				if let match = found.first(where: { $0.name == name && $0.nodeID.contains("-\(name)-\(path):") }) {
					return match
				}
			}
		}
		return SearchMatchEngine.searchTreeNodes(
			(path as NSString).lastPathComponent, in: scanState.treeNodes, expandedIDs: [], visibleOnly: false
		)
		.first { $0.nodeID == path }
	}
}
