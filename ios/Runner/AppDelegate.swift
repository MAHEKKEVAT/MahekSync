import Flutter
import UIKit
import PDFKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PanDocumentReader") else {return}
    let channel = FlutterMethodChannel(name:"maheksync/pan_reader", binaryMessenger:registrar.messenger())
    let queue = DispatchQueue(label:"maheksync.panReader", qos:.userInitiated)
    var running: VNRecognizeTextRequest?
    var activeId: Int?
    channel.setMethodCallHandler { call, reply in
      if call.method == "cancel" {
        if activeId == (call.arguments as? Int) { running?.cancel() }
        reply(nil)
        return
      }
      guard let args = call.arguments as? [String: Any],
            let data = args["bytes"] as? FlutterStandardTypedData else {
        reply(FlutterError(code:"invalid",message:"Invalid document",details:nil))
        return
      }
      if call.method == "pdf" {
        queue.async {
          autoreleasepool {
            guard let pdf = PDFDocument(data:data.data), !pdf.isLocked,
                  (1...12).contains(pdf.pageCount) else {
              DispatchQueue.main.async { reply(nil) }
              return
            }
            var pages = [String]()
            for i in 0..<pdf.pageCount {
              guard let page = pdf.page(at:i) else {break}
              let size=page.bounds(for:.mediaBox).size
              guard size.width*size.height <= 4000000 else {break}
              pages.append(page.string ?? "")
            }
            let result = pages.count == pdf.pageCount ? pages : nil
            DispatchQueue.main.async { reply(result) }
          }
        }
        return
      }
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = false
      if #available(iOS 15.0, *) {
        let supported = (try? request.supportedRecognitionLanguages()) ?? []
        let languages = (args["language"] as? String) ?? "eng"
        let requested = ["en-US"] + (languages.contains("hin") ? ["hi-IN"] : []) + (languages.contains("guj") ? ["gu-IN"] : [])
        let available = requested.filter { supported.contains($0) }
        if !available.isEmpty {request.recognitionLanguages = available}
      }
      running = request
      activeId = args["id"] as? Int
      queue.async {
        autoreleasepool {
          do {
            try VNImageRequestHandler(data:data.data,options:[:]).perform([request])
            let text = (request.results ?? []).compactMap { observation -> String? in
              guard let candidate = observation.topCandidates(1).first else { return nil }
              return candidate.confidence >= 0.65 ? candidate.string : "�"
            }.joined(separator:"\n")
            DispatchQueue.main.async { if running === request {running = nil}; reply(text) }
          } catch {
            DispatchQueue.main.async {
              if running === request { running = nil }
              reply(FlutterError(code:"ocr",message:"Cannot read document",details:nil))
            }
          }
        }
      }
    }
  }
}
