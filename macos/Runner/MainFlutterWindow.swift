import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    // Chat-shaped window: narrow and tall, centered on first launch.
    self.title = "AI 번역 채팅"
    self.setContentSize(NSSize(width: 520, height: 760))
    self.minSize = NSSize(width: 380, height: 500)
    self.center()
    self.setFrameAutosaveName("MainWindow")

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
