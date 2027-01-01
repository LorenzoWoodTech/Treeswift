//
//  TypeReport.swift
//  Treeswift
//
//  What a scan found, type by type, in a small file another app on this Mac can read (Markpad's App Studio
//  shows it beside a type). Unlike the scan cache it outlives an edit to the sources: its date says how old it is.
//  Written at: ~/Library/Application Support/Treeswift/Reports/<configuration UUID>.json
//

import Foundation
import PeripheryKit
import SourceGraph
import SystemPackage

nonisolated struct TypeReport: Codable, Sendable {
	static let currentFormat = "treeswift-types/1"

	struct Issue: Codable, Sendable {
		let line: Int
		let text: String
	}

	struct User: Codable, Sendable, Hashable {
		let name: String
		let path: String
		let line: Int
	}

	struct TypeEntry: Codable, Sendable {
		let name: String
		/// struct, class, enum, protocol, or an extension's kind.
		let kind: String
		/// From the project's folder, as every path here; a file outside it keeps its full path.
		let path: String
		let line: Int
		let issues: [Issue]
		/// The types, or top-level functions and properties, that name it.
		let usedBy: [User]
	}

	let format: String
	/// The .xcodeproj or Package.swift.
	let project: String
	let scannedAt: Date
	let types: [TypeEntry]

	init(project: String, graph: SourceGraph, scanResults: [ScanResult], scannedAt: Date = Date()) {
		format = Self.currentFormat
		self.project = project
		self.scannedAt = scannedAt

		let root = (project as NSString).deletingLastPathComponent
		func path(of location: Location) -> String {
			let full = location.file.path.string
			return full.hasPrefix(root + "/") ? String(full.dropFirst(root.count + 1)) : full
		}

		// An issue belongs to the innermost type around it: the type itself, or the one it is a member of.
		var issues: [Declaration: [Issue]] = [:]
		for result in scanResults {
			guard let type = Self.chain(from: result.declaration).first(where: Self.isType) else { continue }
			let text = ScanResultHelper.formatAttributedDescription(declaration: result.declaration, scanResult: result)
			issues[type, default: []].append(Issue(
				line: ScanResultHelper.location(from: result.declaration).line,
				text: String(text.characters)
			))
		}

		types = graph.allDeclarations.filter(Self.isType).sorted { $0.location < $1.location }.map { type in
			let users = graph.references(to: type).compactMap { reference -> User? in
				let owners = Self.chain(from: reference.parent)
				// Its own members naming it aren't a use of it.
				guard !owners.contains(type), let user = owners.first(where: Self.isType) ?? owners.last,
				      user.kind.isExtensionKind == false || user.name != type.name else { return nil }
				return User(name: user.name, path: path(of: user.location), line: user.location.line)
			}
			return TypeEntry(
				name: type.name,
				kind: type.kind.rawValue,
				path: path(of: type.location),
				line: type.location.line,
				issues: (issues[type] ?? []).sorted { $0.line < $1.line },
				usedBy: Set(users).sorted { ($0.name, $0.path, $0.line) < ($1.name, $1.path, $1.line) }
			)
		}
	}

	private static func isType(_ declaration: Declaration) -> Bool {
		switch declaration.kind {
		case .class, .struct, .enum, .protocol: true
		default: declaration.kind.isExtensionKind
		}
	}

	/// The declaration, then everything around it, innermost first.
	private static func chain(from declaration: Declaration?) -> [Declaration] {
		Array(sequence(first: declaration) { $0?.parent }.compactMap(\.self))
	}

	// MARK: - On disk

	private static let directory = URL.applicationSupportDirectory.appending(path: "Treeswift/Reports")

	private static func url(for configurationID: UUID) -> URL {
		directory.appending(path: "\(configurationID.uuidString).json")
	}

	func write(for configurationID: UUID) throws {
		let encoder = JSONEncoder()
		encoder.dateEncodingStrategy = .iso8601
		try FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true)
		try encoder.encode(self).write(to: Self.url(for: configurationID), options: .atomic)
	}

	static func delete(for configurationID: UUID) {
		try? FileManager.default.removeItem(at: url(for: configurationID))
	}
}
