//
//  LoginWindowChrome.swift
//  mystabx
//
//  Frameless window chrome (login + post-login main): transparent titlebar +
//  fullSizeContentView; traffic lights remain; content can draw under them;
//  background drag enabled when `enabled` is true.
//

import AppKit
import SwiftUI

struct LoginWindowChrome: NSViewRepresentable {
    var enabled: Bool = true

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            Self.apply(to: view.window, enabled: enabled)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            Self.apply(to: nsView.window, enabled: enabled)
        }
    }

    static func apply(to window: NSWindow?, enabled: Bool) {
        guard let window else { return }
        if enabled {
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.styleMask.insert(.fullSizeContentView)
            window.isMovableByWindowBackground = true
            window.toolbar = nil
        } else {
            window.titleVisibility = .visible
            window.titlebarAppearsTransparent = false
            window.styleMask.remove(.fullSizeContentView)
            window.isMovableByWindowBackground = false
        }
    }
}
