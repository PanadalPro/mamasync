import Cocoa
import FlutterMacOS
import ServiceManagement

@main
class AppDelegate: FlutterAppDelegate {
    private static let didRequestLaunchAtLoginKey =
        "didRequestLaunchAtLogin"

    private var pendingDocumentPaths: [String] = []
    private var documentChannel: FlutterMethodChannel?
    private var flutterIsReady = false

    // MARK: - Flutter document channel

    func configureDocumentChannel(
        binaryMessenger: FlutterBinaryMessenger
    ) {
        let channel = FlutterMethodChannel(
            name: "ai.atendai.mamasync/documents",
            binaryMessenger: binaryMessenger
        )

        channel.setMethodCallHandler { [weak self] call, result in
            guard let self else {
                result(
                    FlutterError(
                        code: "APP_DELEGATE_UNAVAILABLE",
                        message: "AppDelegate is unavailable.",
                        details: nil
                    )
                )
                return
            }

            switch call.method {
            case "initializeDocumentOpening":
                self.flutterIsReady = true

                let paths = self.pendingDocumentPaths
                self.pendingDocumentPaths.removeAll()

                result(paths)

            default:
                result(FlutterMethodNotImplemented)
            }
        }

        documentChannel = channel
    }

    // MARK: - Opening MamaSync documents

    override func application(
        _ application: NSApplication,
        open urls: [URL]
    ) {
        let paths =
            urls
            .filter { $0.isFileURL }
            .map { $0.path }

        receiveDocumentPaths(paths)
    }

    override func application(
        _ sender: NSApplication,
        openFiles filenames: [String]
    ) {
        receiveDocumentPaths(filenames)

        sender.reply(toOpenOrPrint: .success)
    }

    private func receiveDocumentPaths(_ paths: [String]) {
        guard !paths.isEmpty else {
            return
        }

        if flutterIsReady, let documentChannel {
            documentChannel.invokeMethod(
                "documentsOpened",
                arguments: paths
            )
        } else {
            pendingDocumentPaths.append(contentsOf: paths)
        }
    }

    // MARK: - Application lifecycle

    override func applicationDidFinishLaunching(
        _ notification: Notification
    ) {
        super.applicationDidFinishLaunching(notification)
        registerLaunchAtLoginIfNeeded()
    }

    private func registerLaunchAtLoginIfNeeded() {
        let bundleURL = Bundle.main.bundleURL.standardizedFileURL
        let applicationDirectories = FileManager.default.urls(
            for: .applicationDirectory,
            in: [.localDomainMask, .userDomainMask]
        )
        let isInstalled = applicationDirectories.contains { directory in
            bundleURL.path.hasPrefix(directory.standardizedFileURL.path + "/")
        }
        guard isInstalled else {
            return
        }

        let defaults = UserDefaults.standard
        if #available(macOS 13.0, *) {
            registerModernLaunchAtLogin(defaults: defaults)
        } else {
            registerLegacyLaunchAtLogin(
                bundleURL: bundleURL,
                defaults: defaults
            )
        }
    }

    @available(macOS 13.0, *)
    private func registerModernLaunchAtLogin(defaults: UserDefaults) {
        let service = SMAppService.mainApp

        if service.status == .enabled || service.status == .requiresApproval {
            defaults.set(true, forKey: Self.didRequestLaunchAtLoginKey)
            return
        }

        // Do not undo a later choice made by the user in Login Items.
        guard !defaults.bool(forKey: Self.didRequestLaunchAtLoginKey),
              service.status == .notRegistered
        else {
            return
        }

        // This is a one-time request. A denial or a later disable remains the
        // user's decision and can still be changed in System Settings.
        defaults.set(true, forKey: Self.didRequestLaunchAtLoginKey)
        do {
            try service.register()
        } catch {
            NSLog("MamaSync: could not register launch at login: %@", "\(error)")
        }
    }

    private func registerLegacyLaunchAtLogin(
        bundleURL: URL,
        defaults: UserDefaults
    ) {
        guard !defaults.bool(forKey: Self.didRequestLaunchAtLoginKey) else {
            return
        }

        let fileManager = FileManager.default
        let launchAgentsURL = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
        let agentURL = launchAgentsURL
            .appendingPathComponent("ai.atendai.mamasync.plist")
        let propertyList: [String: Any] = [
            "Label": "ai.atendai.mamasync",
            "ProgramArguments": [
                "/usr/bin/open",
                "-gj",
                bundleURL.path,
                "--args",
                "--autostart",
            ],
            "RunAtLoad": true,
        ]

        do {
            let data = try PropertyListSerialization.data(
                fromPropertyList: propertyList,
                format: .xml,
                options: 0
            )
            try fileManager.createDirectory(
                at: launchAgentsURL,
                withIntermediateDirectories: true
            )

            if fileManager.fileExists(atPath: agentURL.path) {
                if try Data(contentsOf: agentURL) == data {
                    defaults.set(true, forKey: Self.didRequestLaunchAtLoginKey)
                    return
                }
                try fileManager.removeItem(at: agentURL)
            }

            guard fileManager.createFile(
                atPath: agentURL.path,
                contents: data
            ) else {
                throw NSError(
                    domain: "ai.atendai.mamasync",
                    code: 1,
                    userInfo: [
                        NSLocalizedDescriptionKey:
                            "Could not create the login LaunchAgent."
                    ]
                )
            }
            defaults.set(true, forKey: Self.didRequestLaunchAtLoginKey)
        } catch {
            NSLog(
                "MamaSync: could not create launch-at-login agent: %@",
                "\(error)"
            )
        }
    }

    override func applicationShouldTerminateAfterLastWindowClosed(
        _ sender: NSApplication
    ) -> Bool {
        // MamaSync sigue ejecutándose aunque la ventana esté cerrada u oculta.
        false
    }

    override func applicationSupportsSecureRestorableState(
        _ app: NSApplication
    ) -> Bool {
        true
    }
}
