import SwiftUI
import UIKit
import Speech
import AVFoundation

/// اللغات اللي نترجم لها الكلام العربي
struct VLang: Identifiable {
    let id: String     // رمز الترجمة
    let name: String
    let voice: String  // رمز الصوت للقراءة
}

let voiceLangs: [VLang] = [
    VLang(id: "en", name: "English", voice: "en-US"), VLang(id: "ur", name: "اردو", voice: "ur-PK"),
    VLang(id: "hi", name: "हिन्दी", voice: "hi-IN"), VLang(id: "bn", name: "বাংলা", voice: "bn-IN"),
    VLang(id: "fr", name: "Français", voice: "fr-FR"), VLang(id: "es", name: "Español", voice: "es-ES"),
    VLang(id: "de", name: "Deutsch", voice: "de-DE"), VLang(id: "tr", name: "Türkçe", voice: "tr-TR"),
    VLang(id: "fa", name: "فارسی", voice: "fa-IR"), VLang(id: "ru", name: "Русский", voice: "ru-RU"),
    VLang(id: "zh-CN", name: "中文", voice: "zh-CN"), VLang(id: "it", name: "Italiano", voice: "it-IT"),
    VLang(id: "pt", name: "Português", voice: "pt-BR"), VLang(id: "id", name: "Indonesia", voice: "id-ID"),
    VLang(id: "sw", name: "Kiswahili", voice: "sw-KE"), VLang(id: "ja", name: "日本語", voice: "ja-JP"),
    VLang(id: "ko", name: "한국어", voice: "ko-KR"), VLang(id: "tl", name: "Filipino", voice: "fil-PH"),
    VLang(id: "ml", name: "മലയാളം", voice: "ml-IN"), VLang(id: "ta", name: "தமிழ்", voice: "ta-IN")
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
        SFSpeechRecognizer.requestAuthorization { [weak self] st in
            let ok: Bool = st == .authorized
            DispatchQueue.main.async { [weak self] in self?.afterSpeechAuth(ok) }
        }
    }

    private func afterSpeechAuth(_ ok: Bool) {
        guard ok else { status = "اسمح «بالتعرّف على الكلام» من الإعدادات 🔓"; return }
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async { [weak self] in self?.afterMicAuth(granted) }
        }
    }

    private func afterMicAuth(_ ok: Bool) {
        guard ok else { status = "اسمح للمايكروفون من الإعدادات 🎤"; return }
        begin()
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
        let tap: AVAudioNodeTapBlock = { buffer, _ in req.append(buffer) }
        input.installTap(onBus: 0, bufferSize: 1024, format: format, block: tap)
        engine.prepare()
        do { try engine.start() } catch { status = "ما قدرنا نشغّل المايكروفون"; return }
        listening = true
        status = "🎙️ تكلّم الحين… واضغط ⏹ لما تخلص"
        let onResult: (SFSpeechRecognitionResult?, Error?) -> Void = { [weak self] res, err in
            let text: String? = res?.bestTranscription.formattedString
            let isDone: Bool = err != nil || (res?.isFinal ?? false)
            DispatchQueue.main.async { [weak self] in self?.update(text, isDone) }
        }
        task = rec.recognitionTask(with: req, resultHandler: onResult)
    }

    private func update(_ text: String?, _ isDone: Bool) {
        if let t = text { heard = t }
        if isDone { finish() }
    }

    func stop() {
        request?.endAudio()
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        listening = false
        status = "جاري الترجمة… ⏳"
        // لو ما وصلت النتيجة النهائية خلال ثانيتين نكمل بالموجود
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            self?.finish()
        }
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
        let handler: (Data?, URLResponse?, Error?) -> Void = { [weak self] data, _, err in
            let parsed: (String?, String) = VoiceTranslator.parse(data, err)
            DispatchQueue.main.async { [weak self] in
                self?.done(parsed.0, parsed.1)
            }
        }
        let job: URLSessionDataTask = URLSession.shared.dataTask(with: url, completionHandler: handler)
        job.resume()
    }

    /// يقرأ رد خدمة الترجمة: (الترجمة، رسالة الخطأ)
    static func parse(_ data: Data?, _ err: Error?) -> (String?, String) {
        let fail = "تأكد من الإنترنت وحاول مرة ثانية 📶"
        if err != nil { return (nil, fail) }
        guard let data = data else { return (nil, fail) }
        guard let obj = try? JSONSerialization.jsonObject(with: data, options: []) else { return (nil, fail) }
        guard let j = obj as? [String: Any] else { return (nil, fail) }
        guard let rd = j["responseData"] as? [String: Any] else { return (nil, fail) }
        guard let t = rd["translatedText"] as? String else { return (nil, fail) }
        if t.uppercased().contains("MYMEMORY WARNING") { return (nil, "وصلت حد الترجمة اليومي، جرّب بكرة 🙏") }
        return (t, "")
    }

    private func done(_ out: String?, _ msg: String) {
        busy = false
        if let o = out, !o.isEmpty {
            result = o
            copyResult()
            status = "✅ جاهزة! ارجع للمحادثة، وافتح 🌐 في الكيبورد واضغط «📥 أدرج الترجمة»"
        } else {
            status = msg
        }
    }

    /// نحط الترجمة في الحافظة (نص عادي + نوع خاص يعرفه الكيبورد)، وتنمسح بعد 10 دقائق
    func copyResult() {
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
        let code = voiceLangs.first(where: { $0.id == target })?.voice ?? "en-US"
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

    let purple = LinearGradient(colors: [Color(red: 0.42, green: 0.07, blue: 0.8), Color(red: 0.15, green: 0.46, blue: 0.99)], startPoint: .topLeading, endPoint: .bottomTrailing)

    @ViewBuilder var micCircle: some View {
        if v.listening {
            Circle().fill(Color.red).frame(width: 132, height: 132).shadow(color: Color.black.opacity(0.35), radius: 14, x: 0, y: 8)
        } else {
            Circle().fill(purple).frame(width: 132, height: 132).shadow(color: Color.black.opacity(0.35), radius: 14, x: 0, y: 8)
        }
    }

    func langChip(_ l: VLang) -> some View {
        let on = to == l.id
        let label = (on ? "✓ " : "") + l.name
        let bg: Color = on ? Color.white.opacity(0.85) : Color.white.opacity(0.12)
        let fg: Color = on ? Color(red: 0.17, green: 0.08, blue: 0.44) : Color.white
        return Button(action: {
            to = l.id
            UserDefaults.standard.set(l.id, forKey: "vlang")
        }) {
            Text(label).font(.subheadline.bold()).padding(.horizontal, 14).padding(.vertical, 8)
                .background(bg).foregroundColor(fg).cornerRadius(12)
        }
        .disabled(v.listening)
    }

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

                if !store.pro { proCard } else { voiceSection }
            }
            .padding(18)
        }
        .foregroundColor(.white)
        .background(Color(red: 0.07, green: 0.04, blue: 0.18).ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
    }

    var proCard: some View {
        VStack(spacing: 10) {
            Text("⭐ الترجمة الصوتية من مميزات Pro").font(.headline)
            Button(action: { Task { await store.buy() } }) {
                Text("⭐ اشترِ Pro" + (store.product.map { " — " + $0.displayPrice } ?? ""))
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12).background(gold)
                    .foregroundColor(Color(red: 0.17, green: 0.08, blue: 0.44)).cornerRadius(14)
            }
            if !store.msg.isEmpty { Text(store.msg).font(.footnote).foregroundColor(Color.white.opacity(0.85)) }
        }
        .padding(16).background(Color.white.opacity(0.08)).cornerRadius(20)
    }

    var voiceSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("ترجم إلى:").font(.subheadline.bold())
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(voiceLangs) { l in langChip(l) }
                    }
                }
            }
            Button(action: { v.toggle(to: to) }) {
                ZStack {
                    micCircle
                    Text(v.listening ? "⏹" : "🎤").font(.system(size: 54))
                }
            }
            .disabled(v.busy)
            .padding(.vertical, 6)
            Text(v.status).font(.subheadline.bold()).multilineTextAlignment(.center).foregroundColor(Color.white.opacity(0.9))
            if !v.heard.isEmpty { heardCard }
            if !v.result.isEmpty { resultCard }
        }
    }

    var heardCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("🗣️ قلت:").font(.caption.bold()).foregroundColor(Color.white.opacity(0.7))
            Text(v.heard).font(.body)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Color.white.opacity(0.08)).cornerRadius(16)
    }

    var resultCard: some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 10) {
                Text("🌍 الترجمة:").font(.caption.bold()).foregroundColor(Color.white.opacity(0.7))
                Text(v.result).font(.title3.bold()).textSelection(.enabled)
                HStack(spacing: 10) {
                    Button(action: { v.speak() }) {
                        Text("🔊 اسمعها").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 10).background(Color.white.opacity(0.14)).cornerRadius(12)
                    }
                    Button(action: { v.copyResult(); v.status = "📋 انسخت ✅" }) {
                        Text("📋 نسخ").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 10).background(Color.white.opacity(0.14)).cornerRadius(12)
                    }
                }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Color.white.opacity(0.12)).cornerRadius(16)
            Text("👈 ارجع للمحادثة من زر الرجوع فوق يسار الشاشة، وافتح 🌐 الترجمة في الكيبورد واضغط «📥 أدرج الترجمة»")
                .font(.footnote).foregroundColor(Color.white.opacity(0.7)).multilineTextAlignment(.center)
        }
    }
}
