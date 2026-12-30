import SwiftUI
import UIKit
import Speech
import AVFoundation

/// اللغات اللي نترجم لها الكلام العربي
let voiceLangs: [(String, String, String)] = [
    ("en", "English", "en-US"), ("ur", "اردو", "ur-PK"), ("hi", "हिन्दी", "hi-IN"), ("bn", "বাংলা", "bn-IN"),
    ("fr", "Français", "fr-FR"), ("es", "Español", "es-ES"), ("de", "Deutsch", "de-DE"), ("tr", "Türkçe", "tr-TR"),
    ("fa", "فارسی", "fa-IR"), ("ru", "Русский", "ru-RU"), ("zh-CN", "中文", "zh-CN"), ("it", "Italiano", "it-IT"),
    ("pt", "Português", "pt-BR"), ("id", "Indonesia", "id-ID"), ("sw", "Kiswahili", "sw-KE"), ("ja", "日本語", "ja-JP"),
    ("ko", "한국어", "ko-KR"), ("tl", "Filipino", "fil-PH"), ("ml", "മലയാളം", "ml-IN"), ("ta", "தமிழ்", "ta-IN")
]

/// تسمع العربي ← تحوّله لنص ← تترجمه ← تحطه في الحافظة عشان الكيبورد يكتبه
final class VoiceTranslator: NSObject, ObservableObject {
    static let pbType = "com.salemaljabri.magickb.voice"
    @Published var heard = ""
    @Published var result = ""
    @Published var listening = false
    @Published var busy = false
    @Published var status = "اضغط 🎤 وتكلّم بالعربي"

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ar-SA"))
    private let synth = AVSpeechSynthesizer()
    private var target = "en"
    private var finished = false

    func toggle(to: String) {
        if listening { stop() } else { start(to: to) }
    }

    func start(to: String) {
        target = to
        SFSpeechRecognizer.requestAuthorization { st in
            DispatchQueue.main.async {
                guard st == .authorized else { self.status = "اسمح «بالتعرّف على الكلام» من الإعدادات 🔓"; return }
                AVAudioSession.sharedInstance().requestRecordPermission { ok in
                    DispatchQueue.main.async {
                        guard ok else { self.status = "اسمح للمايكروفون من الإعدادات 🎤"; return }
                        self.begin()
                    }
                }
            }
        }
    }

    private func begin() {
        guard let rec = recognizer, rec.isAvailable else { status = "خدمة التعرّف على الكلام مو متوفرة الحين، جرّب بعد شوي"; return }
        task?.cancel(); task = nil
        synth.stopSpeaking(at: .immediate)
        heard = ""; result = ""; finished = false
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch { status = "ما قدرنا نشغّل المايكروفون"; return }
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        if rec.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
        request = req
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in req.append(buffer) }
        engine.prepare()
        do { try engine.start() } catch { status = "ما قدرنا نشغّل المايكروفون"; return }
        listening = true
        status = "🎙️ تكلّم الحين… واضغط ⏹ لما تخلص"
        task = rec.recognitionTask(with: req) { [weak self] res, err in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let res = res { self.heard = res.bestTranscription.formattedString }
                if err != nil || (res?.isFinal ?? false) { self.finish() }
            }
        }
    }

    func stop() {
        request?.endAudio()
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        listening = false
        status = "جاري الترجمة… ⏳"
        // لو ما وصلت النتيجة النهائية خلال ثانيتين نكمل بالموجود
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.finish() }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request = nil
        task?.cancel(); task = nil
        listening = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        let text = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { status = "ما سمعتك 🙉 اضغط 🎤 وجرّب مرة ثانية"; return }
        translate(text)
    }

    func translate(_ text: String) {
        busy = true
        status = "جاري الترجمة… ⏳"
        var comps = URLComponents(string: "https://api.mymemory.translated.net/get")!
        comps.queryItems = [URLQueryItem(name: "q", value: String(text.prefix(480))), URLQueryItem(name: "langpair", value: "ar|" + target)]
        guard let url = comps.url else { busy = false; return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, err in
            var out: String?
            var msg = "تأكد من الإنترنت وحاول مرة ثانية 📶"
            if err == nil, let data = data,
               let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let rd = j["responseData"] as? [String: Any], let t = rd["translatedText"] as? String {
                if t.uppercased().contains("MYMEMORY WARNING") { msg = "وصلت حد الترجمة اليومي، جرّب بكرة 🙏" } else { out = t }
            }
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.busy = false
                if let o = out, !o.isEmpty {
                    self.result = o
                    self.copy()
                    self.status = "✅ جاهزة! ارجع للمحادثة، وافتح 🌐 في الكيبورد واضغط «📥 أدرج الترجمة»"
                } else { self.status = msg }
            }
        }.resume()
    }

    /// نحط الترجمة في الحافظة (نص عادي + نوع خاص يعرفه الكيبورد)، وتنمسح بعد 10 دقائق
    func copy() {
        guard !result.isEmpty else { return }
        let data = Data(result.utf8)
        UIPasteboard.general.setItems([["public.utf8-plain-text": result, Self.pbType: data]],
                                      options: [.expirationDate: Date().addingTimeInterval(600)])
    }

    func speak() {
        guard !result.isEmpty else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: result)
        let code = voiceLangs.first { $0.0 == target }?.2 ?? "en-US"
        u.voice = AVSpeechSynthesisVoice(language: code)
        synth.speak(u)
    }
}

struct VoiceView: View {
    @ObservedObject var store: Store
    @StateObject private var v = VoiceTranslator()
    @State private var to: String
    @Environment(\.dismiss) private var dismiss

    init(store: Store, to: String) {
        self.store = store
        _to = State(initialValue: to)
    }
    let gold = LinearGradient(colors: [Color(red: 1, green: 0.82, blue: 0.4), Color(red: 1, green: 0.62, blue: 0.26)], startPoint: .leading, endPoint: .trailing)

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Text("🎤 الترجمة الصوتية").font(.title2.bold())
                    Spacer()
                    Button { dismiss() } label: { Text("✕").font(.title3.bold()).frame(width: 36, height: 36).background(Color.white.opacity(0.12)).clipShape(Circle()) }
                }
                Text("تكلّم بالعربي، ونترجم كلامك للغة اللي تختارها، وتكتبه بالكيبورد في أي محادثة.")
                    .font(.subheadline).foregroundColor(.white.opacity(0.75)).frame(maxWidth: .infinity, alignment: .leading)

                if !store.pro {
                    VStack(spacing: 10) {
                        Text("⭐ الترجمة الصوتية من مميزات Pro").font(.headline)
                        Button { Task { await store.buy() } } label: {
                            Text("⭐ اشترِ Pro" + (store.product.map { " — " + $0.displayPrice } ?? ""))
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12).background(gold)
                                .foregroundColor(Color(red: 0.17, green: 0.08, blue: 0.44)).cornerRadius(14)
                        }
                        if !store.msg.isEmpty { Text(store.msg).font(.footnote).foregroundColor(.white.opacity(0.85)) }
                    }
                    .padding(16).background(Color.white.opacity(0.08)).cornerRadius(20)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ترجم إلى:").font(.subheadline.bold())
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(voiceLangs, id: \.0) { l in
                                    Button { to = l.0; UserDefaults.standard.set(l.0, forKey: "vlang") } label: {
                                        Text((to == l.0 ? "✓ " : "") + l.1).font(.subheadline.bold()).padding(.horizontal, 14).padding(.vertical, 8)
                                            .background(to == l.0 ? Color.white.opacity(0.85) : Color.white.opacity(0.12))
                                            .foregroundColor(to == l.0 ? Color(red: 0.17, green: 0.08, blue: 0.44) : .white).cornerRadius(12)
                                    }
                                    .disabled(v.listening)
                                }
                            }
                        }
                    }

                    Button { v.toggle(to: to) } label: {
                        ZStack {
                            Circle().fill(v.listening ? AnyShapeStyle(Color.red) : AnyShapeStyle(LinearGradient(colors: [Color(red: 0.42, green: 0.07, blue: 0.8), Color(red: 0.15, green: 0.46, blue: 0.99)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                                .frame(width: 132, height: 132).shadow(color: .black.opacity(0.35), radius: 14, y: 8)
                            Text(v.listening ? "⏹" : "🎤").font(.system(size: 54))
                        }
                    }
                    .disabled(v.busy)
                    .padding(.vertical, 6)

                    Text(v.status).font(.subheadline.bold()).multilineTextAlignment(.center).foregroundColor(.white.opacity(0.9))

                    if !v.heard.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("🗣️ قلت:").font(.caption.bold()).foregroundColor(.white.opacity(0.7))
                            Text(v.heard).font(.body)
                        }
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Color.white.opacity(0.08)).cornerRadius(16)
                    }
                    if !v.result.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("🌍 الترجمة:").font(.caption.bold()).foregroundColor(.white.opacity(0.7))
                            Text(v.result).font(.title3.bold()).textSelection(.enabled)
                            HStack(spacing: 10) {
                                Button { v.speak() } label: { Text("🔊 اسمعها").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 10).background(Color.white.opacity(0.14)).cornerRadius(12) }
                                Button { v.copy(); v.status = "📋 انسخت ✅" } label: { Text("📋 نسخ").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 10).background(Color.white.opacity(0.14)).cornerRadius(12) }
                            }
                        }
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Color.white.opacity(0.12)).cornerRadius(16)
                        Text("👈 ارجع للمحادثة من زر الرجوع فوق يسار الشاشة، وافتح 🌐 الترجمة في الكيبورد واضغط «📥 أدرج الترجمة»")
                            .font(.footnote).foregroundColor(.white.opacity(0.7)).multilineTextAlignment(.center)
                    }
                }
            }
            .padding(18)
        }
        .foregroundColor(.white)
        .background(Color(red: 0.07, green: 0.04, blue: 0.18).ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
    }
}
