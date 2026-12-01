import AudioToolbox
import AVFoundation
import CoreLocation
import Flutter
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let cihaz = Cihaz()
  private let pusula = Pusula()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Uygulama açıkken de vakit bildirimleri görünsün.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    // Günlük senkron (Dart'taki Senkron.gorevAdi ile aynı ad, Info.plist'te de kayıtlı).
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "gunluk-senkron", earliestBeginInSeconds: NSNumber(value: 12 * 60 * 60))
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Arka plan görevi ayrı bir motorda çalışır; eklentiler orada da kayıtlı olmalı.
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "Mihrabim") else { return }
    let messenger = registrar.messenger()
    FlutterMethodChannel(name: "namaz_vakti/cihaz", binaryMessenger: messenger)
      .setMethodCallHandler(cihaz.handle)
    FlutterEventChannel(name: "namaz_vakti/pusula", binaryMessenger: messenger)
      .setStreamHandler(pusula)
  }
}

/// Android'deki MainActivity kanalının iOS karşılığı: ezan sesi seçme ve önizleme.
/// Pil kısıtlaması iOS'ta yok; ses tuşları uygulamaya verilmiyor.
final class Cihaz: NSObject, UIDocumentPickerDelegate {
  private var oynatici: AVAudioPlayer?
  private var durdur: DispatchWorkItem?
  private var bekleyenSecim: FlutterResult?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "pilKisitlamasiYok":
      result(true)
    case "sesCal":
      sesCal(call.arguments as? String)
      result(nil)
    case "sesDur":
      sesDur()
      result(nil)
    case "sesSec":
      sesSec(result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Bildirim sesleri Library/Sounds klasöründen okunur.
  static var sesKlasoru: URL {
    FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("Sounds", isDirectory: true)
  }

  private func sesCal(_ ad: String?) {
    sesDur()
    guard let ad = ad else {
      // Seçili ses yoksa iOS'un varsayılan bildirim sesi.
      AudioServicesPlaySystemSound(1007)
      return
    }
    try? AVAudioSession.sharedInstance().setCategory(.playback)
    oynatici = try? AVAudioPlayer(contentsOf: Cihaz.sesKlasoru.appendingPathComponent(ad))
    oynatici?.play()
    // Önizleme: 8 saniye sonra kendiliğinden susar.
    let zamanlayici = DispatchWorkItem { [weak self] in self?.sesDur() }
    durdur = zamanlayici
    DispatchQueue.main.asyncAfter(deadline: .now() + 8, execute: zamanlayici)
  }

  private func sesDur() {
    durdur?.cancel()
    durdur = nil
    oynatici?.stop()
    oynatici = nil
  }

  private func sesSec(_ result: @escaping FlutterResult) {
    bekleyenSecim?(nil)
    bekleyenSecim = result
    let secici = UIDocumentPickerViewController(forOpeningContentTypes: [.audio], asCopy: true)
    secici.delegate = self
    guard let kok = UIApplication.shared.connectedScenes
      .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController }).first
    else {
      bekleyenSecim = nil
      result(nil)
      return
    }
    var ust = kok
    while let p = ust.presentedViewController { ust = p }
    ust.present(secici, animated: true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    bekleyenSecim?(nil)
    bekleyenSecim = nil
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let sonuc = bekleyenSecim, let kaynak = urls.first else { return }
    bekleyenSecim = nil
    do {
      let klasor = Cihaz.sesKlasoru
      try FileManager.default.createDirectory(at: klasor, withIntermediateDirectories: true)
      for eski in (try? FileManager.default.contentsOfDirectory(at: klasor, includingPropertiesForKeys: nil)) ?? [] {
        try? FileManager.default.removeItem(at: eski)
      }
      let ad = "ezan_\(Int(Date().timeIntervalSince1970)).caf"
      try Cihaz.bildirimSesineCevir(kaynak, hedef: klasor.appendingPathComponent(ad))
      sonuc(["uri": ad, "ad": kaynak.deletingPathExtension().lastPathComponent])
    } catch {
      sonuc(FlutterError(code: "ses", message: error.localizedDescription, details: nil))
    }
  }

  /// iOS bildirim sesi en fazla 30 sn ve PCM olmalı; mp3/m4a gibi dosyalar
  /// ilk 29 saniyesi alınarak .caf'a çevrilir.
  static func bildirimSesineCevir(_ kaynak: URL, hedef: URL) throws {
    let giris = try AVAudioFile(forReading: kaynak)
    let bicim = giris.processingFormat
    let ayar: [String: Any] = [
      AVFormatIDKey: kAudioFormatLinearPCM,
      AVSampleRateKey: bicim.sampleRate,
      AVNumberOfChannelsKey: bicim.channelCount,
      AVLinearPCMBitDepthKey: 16,
      AVLinearPCMIsFloatKey: false,
      AVLinearPCMIsBigEndianKey: false,
    ]
    let cikis = try AVAudioFile(
      forWriting: hedef, settings: ayar, commonFormat: bicim.commonFormat,
      interleaved: bicim.isInterleaved)
    var kalan = AVAudioFramePosition(bicim.sampleRate * 29)
    let parca: AVAudioFrameCount = 8192
    guard let tampon = AVAudioPCMBuffer(pcmFormat: bicim, frameCapacity: parca) else { return }
    while kalan > 0 {
      try giris.read(into: tampon, frameCount: AVAudioFrameCount(min(Int64(parca), kalan)))
      if tampon.frameLength == 0 { break }
      try cikis.write(from: tampon)
      kalan -= AVAudioFramePosition(tampon.frameLength)
    }
  }
}

/// Kıble pusulası: iOS'un kendi kalibre ettiği yön (derece, kuzey = 0).
final class Pusula: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let yonetici = CLLocationManager()
  private var gonder: FlutterEventSink?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    guard CLLocationManager.headingAvailable() else {
      return FlutterError(code: "pusula", message: "Bu telefonda pusula yok.", details: nil)
    }
    gonder = events
    yonetici.delegate = self
    yonetici.headingFilter = 1
    yonetici.startUpdatingHeading()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    yonetici.stopUpdatingHeading()
    gonder = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    gonder?(newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading)
  }

  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
}
