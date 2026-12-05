import AppKit

enum QuitAttempt: Equatable {
    case requested
    case notRunning
    case refused
}

@MainActor
protocol RunningAppProviding {
    func snapshot() -> [AppCandidate]
}

@MainActor
protocol AppQuitRequesting {
    func requestQuit(pid: Int32) -> QuitAttempt
}

@MainActor
protocol AppLifecycleWatching: AnyObject {
    func start(_ handler: @escaping @MainActor () -> Void)
    func stop()
}

extension ActivationKind {
    init(_ policy: NSRunningApplication.ActivationPolicy) {
        switch policy {
        case .regular:
            self = .regular
        case .accessory:
            self = .accessory
        case .prohibited:
            self = .prohibited
        @unknown default:
            self = .unknown
        }
    }
}

@MainActor
struct WorkspaceAppSource: RunningAppProviding {
    func snapshot() -> [AppCandidate] {
        let myPID = ProcessInfo.processInfo.processIdentifier
        return NSWorkspace.shared.runningApplications.map { app in
            AppCandidate(
                bundleIdentifier: app.bundleIdentifier,
                bundlePath: app.bundleURL?.resolvingSymlinksInPath().path,
                localizedName: app.localizedName ?? "",
                processIdentifier: app.processIdentifier,
                activation: ActivationKind(app.activationPolicy),
                isCurrentApp: app.processIdentifier == myPID
            )
        }
    }
}

/// Sends the same quit request as the app's Quit menu.
/// The live process is checked again here, so the panel's list is not trusted
/// on its own. There is no force-quit path.
@MainActor
struct WorkspaceQuitter: AppQuitRequesting {
    var currentBundleIdentifier: String?

    func requestQuit(pid: Int32) -> QuitAttempt {
        let myPID = ProcessInfo.processInfo.processIdentifier
        if pid <= 0 || pid == myPID {
            return .refused
        }
        guard let app = NSRunningApplication(processIdentifier: pid) else {
            return .notRunning
        }
        if app.processIdentifier == myPID {
            return .refused
        }

        let candidate = AppCandidate(
            bundleIdentifier: app.bundleIdentifier,
            bundlePath: app.bundleURL?.resolvingSymlinksInPath().path,
            localizedName: app.localizedName ?? "",
            processIdentifier: app.processIdentifier,
            activation: ActivationKind(app.activationPolicy),
            isCurrentApp: app.processIdentifier == myPID
        )
        guard AppSafety.eligibility(
            of: candidate,
            currentBundleIdentifier: currentBundleIdentifier
        ) == .eligible else {
            return .refused
        }

        return app.terminate() ? .requested : .refused
    }
}

@MainActor
final class WorkspaceActivityMonitor: AppLifecycleWatching {
    private var observers: [NSObjectProtocol] = []

    func start(_ handler: @escaping @MainActor () -> Void) {
        stop()
        let center = NSWorkspace.shared.notificationCenter
        let names = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
        ]
        for name in names {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { _ in
                Task { @MainActor in
                    handler()
                }
            }
            observers.append(token)
        }
    }

    func stop() {
        let center = NSWorkspace.shared.notificationCenter
        for token in observers {
            center.removeObserver(token)
        }
        observers.removeAll()
    }
}

@MainActor
final class IdleActivityMonitor: AppLifecycleWatching {
    func start(_ handler: @escaping @MainActor () -> Void) {}
    func stop() {}
}
