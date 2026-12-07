import AppKit

/// Minimal AppKit shell: one window that proves Swift → ObjC++ → C++ linkage.
final class MainWindowController: NSWindowController {
  private let statusLabel = NSTextField(labelWithString: "")

  convenience init() {
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 640, height: 360),
      styleMask: [.titled, .closable, .miniaturizable, .resizable],
      backing: .buffered,
      defer: false
    )
    window.title = "mystabx"
    window.center()
    self.init(window: window)
    configureContent()
  }

  private func configureContent() {
    guard let content = window?.contentView else { return }

    let version = MystabxBridge.coreVersion()
    let smoke = MystabxBridge.catalogSmoke(withRoot: ".")

    statusLabel.stringValue = """
    mystabx macOS shell

    C++ core version: \(version)
    Bridge smoke: \(smoke)

    AppKit window OK. Business UI comes later.
    """
    statusLabel.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
    statusLabel.textColor = .labelColor
    statusLabel.alignment = .left
    statusLabel.maximumNumberOfLines = 0
    statusLabel.lineBreakMode = .byWordWrapping
    statusLabel.translatesAutoresizingMaskIntoConstraints = false

    content.addSubview(statusLabel)
    NSLayoutConstraint.activate([
      statusLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 24),
      statusLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
      statusLabel.topAnchor.constraint(equalTo: content.topAnchor, constant: 24),
      statusLabel.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -24),
    ])
  }
}
