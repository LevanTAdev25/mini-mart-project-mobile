import Flutter
import CoreText
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let invoices = InvoicePdf()
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "mini_mart/invoice_pdf", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler(invoices.handle)
  }
}

private final class InvoicePdf: NSObject, UIDocumentPickerDelegate {
  private var completion: FlutterResult?
  private var file: URL?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let excel = call.method == "saveExcel"
    guard excel || call.method == "save" else { return result(FlutterMethodNotImplemented) }
    guard completion == nil, let args = call.arguments as? [String: Any],
          let name = args["name"] as? String, !name.contains("/"),
          name.hasSuffix(excel ? ".xlsx" : ".pdf"),
          let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows }).first(where: { $0.isKeyWindow }),
          var presenter = window.rootViewController else {
      return result(FlutterError(code: "invalid", message: nil, details: nil))
    }
    while let top = presenter.presentedViewController { presenter = top }
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let url = directory.appendingPathComponent(name)
    completion = result
    file = url
    do {
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      if excel, let bytes = args["bytes"] as? FlutterStandardTypedData, !bytes.data.isEmpty {
        try bytes.data.write(to: url)
      } else if !excel, let text = args["text"] as? String, !text.isEmpty {
        try render(text, to: url)
      } else {
        throw CocoaError(.fileWriteUnknown)
      }
      let picker: UIDocumentPickerViewController
      if #available(iOS 14, *) {
        picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
      } else {
        picker = UIDocumentPickerViewController(url: url, in: .exportToService)
      }
      picker.delegate = self
      presenter.present(picker, animated: true)
    } catch {
      finish(FlutterError(code: "write", message: nil, details: nil))
    }
  }

  private func render(_ text: String, to url: URL) throws {
    let bounds = CGRect(x: 0, y: 0, width: 595, height: 842)
    let style = NSMutableParagraphStyle()
    style.lineSpacing = 5
    let content = NSAttributedString(string: text, attributes: [
      .font: UIFont.systemFont(ofSize: 14), .paragraphStyle: style, .foregroundColor: UIColor.black
    ])
    let setter = CTFramesetterCreateWithAttributedString(content)
    let path = CGPath(rect: bounds.insetBy(dx: 40, dy: 40), transform: nil)
    var offset = 0
    try UIGraphicsPDFRenderer(bounds: bounds).writePDF(to: url) { context in
      while offset < content.length {
        context.beginPage()
        let cg = context.cgContext
        cg.saveGState()
        cg.textMatrix = .identity
        cg.translateBy(x: 0, y: bounds.height)
        cg.scaleBy(x: 1, y: -1)
        let frame = CTFramesetterCreateFrame(setter, CFRangeMake(offset, 0), path, nil)
        CTFrameDraw(frame, cg)
        cg.restoreGState()
        let length = CTFrameGetVisibleStringRange(frame).length
        guard length > 0 else { break }
        offset += length
      }
    }
    guard offset == content.length else { throw CocoaError(.fileWriteUnknown) }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish(false) }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finish(!urls.isEmpty)
  }

  private func finish(_ result: Any) {
    if let url = file {
      try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }
    file = nil
    let callback = completion
    completion = nil
    callback?(result)
  }
}
