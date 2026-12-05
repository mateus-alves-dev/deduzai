import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    (UIApplication.shared.delegate as? AppDelegate)?.shareIntake.setActive(true)
  }

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    (UIApplication.shared.delegate as? AppDelegate)?.shareIntake.setActive(false)
  }
}

final class ShareIntakeBridge: NSObject, FlutterStreamHandler {
  private static let channel = "br.com.skillo.deduzai/share_intake"
  private var initialRead = false
  private var active = false
  private var sink: FlutterEventSink?

  func register(with messenger: FlutterBinaryMessenger) {
    let methods = FlutterMethodChannel(name: Self.channel, binaryMessenger: messenger)
    methods.setMethodCallHandler { [weak self] call, result in
      guard call.method == "getInitialSharedFile" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let self, !self.initialRead else {
        result(nil)
        return
      }
      self.initialRead = true
      result((try? SharedReceiptInbox())?.takeNext())
      self.emitPending()
    }
    let events = FlutterEventChannel(name: Self.channel + "/events", binaryMessenger: messenger)
    events.setStreamHandler(self)
  }

  func setActive(_ active: Bool) {
    self.active = active
    emitPending()
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    emitPending()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  private func emitPending() {
    guard active, initialRead, let sink, let inbox = try? SharedReceiptInbox() else { return }
    while let payload = inbox.takeNext() {
      sink(payload)
    }
  }
}
