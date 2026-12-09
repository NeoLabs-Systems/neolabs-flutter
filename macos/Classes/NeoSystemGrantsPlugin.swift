import ApplicationServices
import Cocoa
import CoreGraphics
import FlutterMacOS
import Security

/// Reports and repairs the macOS privacy permissions NeoLabs apps depend on.
///
/// macOS ties a privacy permission to the build's code signature. An ad-hoc
/// signed build gets a new signature on every update, so System Settings keeps
/// showing the app as allowed while the permission no longer covers the
/// running build. The plugin remembers which build last held each permission:
/// one that is missing now but was held by another build is stale, and a reset
/// clears the dead entry so the user can switch the app on again.
public final class NeoSystemGrantsPlugin: NSObject, FlutterPlugin {
  private let ledger = SystemGrantLedger(grants: [
    SystemGrant(
      key: "screenRecording",
      tccService: "ScreenCapture",
      settingsAnchor: "Privacy_ScreenCapture",
      isGranted: { CGPreflightScreenCaptureAccess() },
      request: { _ = CGRequestScreenCaptureAccess() }
    ),
    SystemGrant(
      key: "accessibility",
      tccService: "Accessibility",
      settingsAnchor: "Privacy_Accessibility",
      isGranted: SystemGrant.isAccessibilityTrusted,
      request: {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
      }
    ),
  ])

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "neolabs/system_grants",
      binaryMessenger: registrar.messenger
    )
    let instance = NeoSystemGrantsPlugin()
    // Record the build at every launch, so a later update can tell its
    // permissions went stale even if the app never asked before.
    instance.ledger.recordHeld()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let key = (call.arguments as? [String: Any])?["grant"] as? String ?? ""
    do {
      switch call.method {
      case "status":
        result(try ledger.status(key))
      case "reset":
        try ledger.reset(key)
        result(nil)
      case "openSettings":
        try ledger.openSettings(key)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    } catch {
      result(
        FlutterError(
          code: "system_grant_failed",
          message: error.localizedDescription,
          details: nil
        )
      )
    }
  }
}

struct SystemGrant {
  /// Name the Dart side uses.
  let key: String
  /// Service name `tccutil` knows the permission by.
  let tccService: String
  /// Pane of System Settings › Privacy & Security.
  let settingsAnchor: String
  let isGranted: () -> Bool
  /// Registers the app with the permission again and shows the system prompt.
  let request: () -> Void

  static func isAccessibilityTrusted() -> Bool {
    if AXIsProcessTrusted() { return true }
    // AXIsProcessTrusted() can cache false on macOS 14+ after a grant in
    // System Settings; a live read fails with .apiDisabled only when untrusted.
    var value: CFTypeRef?
    let status = AXUIElementCopyAttributeValue(
      AXUIElementCreateSystemWide(),
      kAXFocusedApplicationAttribute as CFString,
      &value
    )
    return status != .apiDisabled
  }
}

final class SystemGrantLedger {
  private let grants: [String: SystemGrant]
  private let build = SystemGrantLedger.currentBuildIdentity()
  private let defaults = UserDefaults.standard

  init(grants: [SystemGrant]) {
    self.grants = Dictionary(uniqueKeysWithValues: grants.map { ($0.key, $0) })
  }

  func recordHeld() {
    for grant in grants.values where grant.isGranted() {
      record(grant)
    }
  }

  /// "granted", "missing", or "stale" (a previous build held it).
  func status(_ key: String) throws -> String {
    let grant = try lookup(key)
    if grant.isGranted() {
      record(grant)
      return "granted"
    }
    guard let build, let recorded = defaults.string(forKey: Self.recordKey(grant)),
          recorded != build
    else {
      return "missing"
    }
    return "stale"
  }

  /// Removes the app's entry for the permission and asks for it again, which
  /// puts the app back in the list, switched off.
  func reset(_ key: String) throws {
    let grant = try lookup(key)
    guard let bundleId = Bundle.main.bundleIdentifier else {
      throw Self.failure("The app has no bundle identifier.")
    }
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
    process.arguments = ["reset", grant.tccService, bundleId]
    process.standardOutput = output
    process.standardError = output
    try process.run()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else {
      let message = String(
        data: output.fileHandleForReading.readDataToEndOfFile(),
        encoding: .utf8
      )?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      throw Self.failure(message.isEmpty ? "tccutil failed." : message)
    }
    defaults.removeObject(forKey: Self.recordKey(grant))
    grant.request()
  }

  func openSettings(_ key: String) throws {
    let grant = try lookup(key)
    let address = "x-apple.systempreferences:com.apple.preference.security?\(grant.settingsAnchor)"
    guard let url = URL(string: address), NSWorkspace.shared.open(url) else {
      throw Self.failure("System Settings could not be opened.")
    }
  }

  private func lookup(_ key: String) throws -> SystemGrant {
    guard let grant = grants[key] else {
      throw Self.failure("Unknown permission \(key).")
    }
    return grant
  }

  private func record(_ grant: SystemGrant) {
    if let build { defaults.set(build, forKey: Self.recordKey(grant)) }
  }

  private static func recordKey(_ grant: SystemGrant) -> String {
    "neolabs.systemGrantBuild.\(grant.key)"
  }

  private static func failure(_ message: String) -> NSError {
    NSError(
      domain: "NeoSystemGrants",
      code: 1,
      userInfo: [NSLocalizedDescriptionKey: message]
    )
  }

  /// The code directory hash, which changes with every rebuilt binary.
  private static func currentBuildIdentity() -> String? {
    var code: SecCode?
    var staticCode: SecStaticCode?
    var info: CFDictionary?
    guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
          SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode,
          SecCodeCopySigningInformation(
            staticCode,
            SecCSFlags(rawValue: kSecCSSigningInformation),
            &info
          ) == errSecSuccess,
          let unique = (info as? [String: Any])?[kSecCodeInfoUnique as String] as? Data
    else {
      return nil
    }
    return unique.map { String(format: "%02x", $0) }.joined()
  }
}
