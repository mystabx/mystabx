import AppKit

// Retain the delegate for the lifetime of the process (NSApplication.delegate is weak).
private let appDelegate = AppDelegate()

let application = NSApplication.shared
application.setActivationPolicy(.regular)
application.delegate = appDelegate
application.run()
