//
//  RowMenu.swift
//  Treeswift
//
//  The right-click menu of a row that also takes clicks
//

import AppKit
import SwiftUI

extension View {
	/// A `contextMenu` that opens in the results tabs too. Inside a macOS `TabView`, a row with a tap gesture or a
	/// button never shows its own: the gesture takes the right-click (seen on macOS 27.3). Here AppKit opens it.
	func rowMenu(@ViewBuilder _ items: @escaping () -> some View) -> some View {
		contextMenu(menuItems: items)
			.overlay(RightClickMenu(items: items))
	}
}

private struct RightClickMenu<Items: View>: NSViewRepresentable {
	@ViewBuilder let items: () -> Items

	func makeNSView(context: Context) -> RightClickMenuView {
		RightClickMenuView()
	}

	func updateNSView(_ view: RightClickMenuView, context: Context) {
		let environment = context.environment
		// Built as it opens, so a long tree makes no menus it never shows.
		view.makeMenu = { NSHostingMenu(rootView: items().environment(\.self, environment)) }
	}
}

/// Takes right-clicks and Control-clicks alone; everything else goes to the row under it.
private final class RightClickMenuView: NSView {
	var makeMenu: (() -> NSMenu)?

	override func hitTest(_ point: NSPoint) -> NSView? {
		guard let event = NSApp.currentEvent else { return nil }
		let opensMenu = event.type == .rightMouseDown
			|| (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
		return opensMenu ? super.hitTest(point) : nil
	}

	override func menu(for event: NSEvent) -> NSMenu? {
		makeMenu?()
	}
}
