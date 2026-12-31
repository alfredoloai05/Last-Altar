import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private var pending: FlutterResult?
  private var temporaryImage: URL?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "club.lastaltar/keepsakes",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "savePng" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let self = self, self.pending == nil,
            let args = call.arguments as? [String: Any],
            let bytes = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "busy", message: "Imagen no disponible.", details: nil))
        return
      }
      let kind = args["portrait"] as? Bool == true ? "Cronica" : "Ciudad"
      let file = FileManager.default.temporaryDirectory
        .appendingPathComponent("LastAltar-\(kind)-\(UUID().uuidString.prefix(8)).png")
      self.pending = result
      self.temporaryImage = file
      let image = bytes.data
      DispatchQueue.global(qos: .userInitiated).async {
        do {
          try image.write(to: file, options: .atomic)
          DispatchQueue.main.async { self.presentExport(file) }
        } catch {
          DispatchQueue.main.async {
            self.finishExport(FlutterError(code: "write", message: "No se pudo guardar.", details: nil))
          }
        }
      }
    }
  }

  private func presentExport(_ file: URL) {
    guard let root = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
      .first(where: { $0.activationState == .foregroundActive })?.windows
      .first(where: { $0.isKeyWindow })?.rootViewController, root.presentedViewController == nil else {
      finishExport(FlutterError(code: "picker", message: "Selector no disponible.", details: nil))
      return
    }
    let picker = UIDocumentPickerViewController(forExporting: [file], asCopy: true)
    picker.modalPresentationStyle = .fullScreen
    picker.delegate = self
    root.present(picker, animated: true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finishExport(false)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finishExport(!urls.isEmpty)
  }

  private func finishExport(_ value: Any) {
    if let file = temporaryImage { try? FileManager.default.removeItem(at: file) }
    temporaryImage = nil
    let answer = pending
    pending = nil
    answer?(value)
  }
}
