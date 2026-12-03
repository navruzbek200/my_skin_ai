import Flutter
import ImageIO
import StoreKit
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let productLabelQueue = DispatchQueue(
    label: "uz.realbeauty.app.product_text", qos: .userInitiated)

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MySkinAIAnalysisBridges") else {
      return
    }
    let messenger = registrar.messenger()

    let storefront = FlutterMethodChannel(name: "uz.realbeauty.app/storefront", binaryMessenger: messenger)
    storefront.setMethodCallHandler { call, result in
      guard call.method == "countryCode" else {
        result(FlutterMethodNotImplemented)
        return
      }
      Task { @MainActor in
        result(await Storefront.current?.countryCode)
      }
    }

    let productText = FlutterMethodChannel(name: "uz.realbeauty.app/product_text", binaryMessenger: messenger)
    productText.setMethodCallHandler { [productLabelQueue] call, result in
      guard call.method == "recognize" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: Any],
        let path = arguments["path"] as? String, path.hasPrefix("/") else {
        result(FlutterError(code: "invalid_image", message: "A local photo path is required.", details: nil))
        return
      }

      productLabelQueue.async {
        let response: Any
        do {
          response = try ProductLabelOCR.recognize(at: URL(fileURLWithPath: path))
        } catch ProductLabelOCR.ReadError.invalidImage {
          response = FlutterError(code: "unreadable_image", message: "The photo could not be read.", details: nil)
        } catch {
          response = FlutterError(code: "recognition_failed", message: "The label could not be read.", details: nil)
        }
        DispatchQueue.main.async { result(response) }
      }
    }
  }
}

enum ProductLabelOCR {
  enum ReadError: Error {
    case invalidImage
  }

  static func recognize(at url: URL) throws -> String {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: 3200,
    ]
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
      throw ReadError.invalidImage
    }

    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    // Ingredient names commonly fall outside standard language dictionaries.
    request.usesLanguageCorrection = false
    if let supportedLanguages = try? request.supportedRecognitionLanguages() {
      let preferred = ["en-US", "ru-RU"].filter(supportedLanguages.contains)
      if !preferred.isEmpty { request.recognitionLanguages = preferred }
    }

    try VNImageRequestHandler(cgImage: image, orientation: .up).perform([request])
    return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
      .joined(separator: "\n")
  }
}
