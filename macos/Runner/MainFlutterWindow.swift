import Cocoa
import FlutterMacOS
import window_manager

class MainFlutterWindow: NSWindow {
    override func awakeFromNib() {
        let flutterViewController = FlutterViewController()

        let windowFrame = frame
        contentViewController = flutterViewController
        setFrame(windowFrame, display: true)

        RegisterGeneratedPlugins(
            registry: flutterViewController
        )

        if let appDelegate = NSApp.delegate as? AppDelegate {
            appDelegate.configureDocumentChannel(
                binaryMessenger: flutterViewController.engine.binaryMessenger
            )
        }

        super.awakeFromNib()
    }

    // window_manager owns the window delegate and close/hide behavior from
    // Dart (see MenuBarController). This override is window_manager's
    // documented hook to keep the window hidden until Dart shows it,
    // preventing a visible flash at launch.
    override func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
        super.order(place, relativeTo: otherWin)
        hiddenWindowAtLaunch()
    }
}
