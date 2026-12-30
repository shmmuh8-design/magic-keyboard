import SwiftUI
import UIKit
import StoreKit

@main
struct MagicKeyboardApp: App {
    var body: some Scene {
        WindowGroup { ContentView().environment(\.layoutDirection, .rightToLeft) }
    }
}

/// شراء Pro لمرة وحدة (StoreKit 2). الكيبورد يقرأ نفس الشراء من حساب أبل.
@MainActor
final class Store: ObservableObject {
    static let proID = "com.salemaljabri.magickeyboard.pro"
    @Published var product: Product?
    @Published var pro = false
    @Published var busy = false
    @Published var msg = ""
    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await r in Transaction.updates {
                if case .verified(let t) = r { await t.finish() }
                await self?.refresh()
            }
        }
        Task { [weak self] in
            await self?.load()
            await self?.refresh()
        }
    }

    func load() async {
        do { product = try await Product.products(for: [Self.proID]).first } catch { product = nil }
    }

    func refresh() async {
        var found = false
        for await r in Transaction.currentEntitlements {
            if case .verified(let t) = r, t.productID == Self.proID, t.revocationDate == nil { found = true }
        }
        pro = found
    }

    func buy() async {
        if product == nil { await load() }
        guard let p = product else { msg = "المتجر مو جاهز، جرّب بعد شوي"; return }
        busy = true
        defer { busy = false }
        do {
            let r = try await p.purchase()
            switch r {
            case .success(let v):
                if case .verified(let t) = v { await t.finish(); pro = true; msg = "تم تفعيل Pro ⭐ شكرًا لك" }
                else { msg = "ما قدرنا نتحقق من الشراء" }
            case .pending: msg = "الدفع قيد المعالجة، بيتفعل Pro أول ما يكتمل"
            case .userCancelled: msg = ""
            @unknown default: msg = ""
            }
        } catch { msg = "ما تم الشراء، جرّب مرة ثانية" }
    }

    func restore() async {
        busy = true
        defer { busy = false }
        try? await AppStore.sync()
        await refresh()
        msg = pro ? "تم استرجاع Pro ✅" : "ما لقينا شراء سابق لهالحساب"
    }
}

struct ContentView: View {
    @StateObject private var store = Store()
    @State private var test = ""
    @State private var voiceTo: VoiceTarget?
    let grad = LinearGradient(colors: [Color(red: 0.42, green: 0.07, blue: 0.8), Color(red: 0.15, green: 0.46, blue: 0.99)], startPoint: .topLeading, endPoint: .bottomTrailing)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    Text("⌨️").font(.system(size: 34)).frame(width: 64, height: 64).background(grad).cornerRadius(18)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("الكيبورد السحري").font(.system(size: 28, weight: .bold))
                        Text("اقتراحات وأسماء، حاسبة، تاريخ، ردود سريعة، ترجمة وخطوط ✨").font(.subheadline).foregroundColor(.white.opacity(0.75))
                    }
                }
                card {
                    Text("فعّل الكيبورد").font(.title3.bold())
                    step("1", "افتح الإعدادات", "اضغط الزر تحت، وبيفتح لك إعدادات التطبيق")
                    step("2", "لوحات المفاتيح", "اضغط «لوحات المفاتيح» وشغّل «الكيبورد السحري»")
                    step("3", "السماح بالوصول الكامل", "شغّله عشان الحافظة والترجمة تشتغل (اختياري)")
                    step("4", "اختره وأنت تكتب", "اضغط 🌐 في أي كيبورد لين يطلع «الكيبورد السحري»")
                    Button {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    } label: {
                        Text("⚙️ افتح الإعدادات").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(LinearGradient(colors: [Color(red: 1, green: 0.82, blue: 0.4), Color(red: 1, green: 0.62, blue: 0.26)], startPoint: .leading, endPoint: .trailing))
                            .foregroundColor(Color(red: 0.17, green: 0.08, blue: 0.44)).cornerRadius(14)
                    }
                }
                card {
                    Text("⭐ الكيبورد السحري Pro").font(.title3.bold())
                    if store.pro {
                        Text("Pro مفعّل ✅ شكرًا لدعمك 💜 كل المميزات مفتوحة.").foregroundColor(.white.opacity(0.85))
                    } else {
                        Text("افتح كل المميزات بشراء مرة وحدة، وتبقى لك للأبد:").foregroundColor(.white.opacity(0.85))
                        Text("🎨 16 خلفية إضافية (العنابي، القهوة، اللبان، الجبل الأخضر، ليلة رمضان…)\n🌐 الترجمة لأكثر من 18 لغة\n🎤 الترجمة الصوتية: تكلّم بالعربي وتنكتب بأي لغة\n✍️ الخطوط المزخرفة").foregroundColor(.white.opacity(0.8))
                        Button {
                            Task { await store.buy() }
                        } label: {
                            Text(store.busy ? "…" : "⭐ اشترِ Pro" + (store.product.map { " — " + $0.displayPrice } ?? ""))
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(LinearGradient(colors: [Color(red: 1, green: 0.82, blue: 0.4), Color(red: 1, green: 0.62, blue: 0.26)], startPoint: .leading, endPoint: .trailing))
                                .foregroundColor(Color(red: 0.17, green: 0.08, blue: 0.44)).cornerRadius(14)
                        }
                        .disabled(store.busy)
                        Button {
                            Task { await store.restore() }
                        } label: {
                            Text("استرجاع المشتريات").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(Color.white.opacity(0.12)).foregroundColor(.white).cornerRadius(12)
                        }
                        .disabled(store.busy)
                    }
                    if !store.msg.isEmpty { Text(store.msg).font(.footnote).foregroundColor(.white.opacity(0.85)) }
                }
                card {
                    Text("🎤 الترجمة الصوتية").font(.title3.bold())
                    Text("تكلّم بالعربي ونترجم كلامك لأكثر من 20 لغة، وتكتبه بالكيبورد في الواتساب وأي محادثة. (Pro)").foregroundColor(.white.opacity(0.8))
                    Button { voiceTo = VoiceTarget(code: UserDefaults.standard.string(forKey: "vlang") ?? "en") } label: {
                        Text("🎤 ابدأ الترجمة الصوتية").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Color.white.opacity(0.16)).foregroundColor(.white).cornerRadius(14)
                    }
                }
                card {
                    Text("جرّبه هنا 👇").font(.title3.bold())
                    TextEditor(text: $test).frame(minHeight: 110).padding(6).background(Color.black.opacity(0.25)).cornerRadius(12)
                }
                card {
                    Text("الجديد ✨").font(.title3.bold())
                    Text("• 1.3: 🎤 الترجمة الصوتية — افتح 🌐 الترجمة في الكيبورد واضغط «🎤 ترجمة صوتية».").foregroundColor(.white.opacity(0.85))
                    Text("• شريط اقتراحات فوق الحروف: يكمّل الكلمة، ويطلع أسماء جهات الاتصال، ويتعلّم كلماتك.\n• معاينة الحرف وأنت تكتب، واللمسة بين حرفين تروح لأقرب حرف.\n• اسحب على المسافة يمين ويسار عشان تحرك المؤشر.\n• مسافتين ورا بعض = نقطة، وحرف كبير تلقائي بالإنجليزي.\n• امسك ⌫ وبعد ثانية يمسح كلمة كلمة.").foregroundColor(.white.opacity(0.8))
                    Text("اضغط ✨ فوق الكيبورد للأدوات: 📋 الحافظة · 📝 المفكرة · 💬 ردود سريعة · 👥 الأسماء · 🧮 الحاسبة · 📅 التاريخ (ميلادي وهجري) · 🌐 الترجمة · 🔗 حساباتي · 😊 إيموجي · ✍️ الخطوط · 🎨 المظهر").foregroundColor(.white.opacity(0.8))
                    Text("حساباتي: اكتب اسم المستخدم في أي خانة، وافتح 🔗 واضغط 💾 جنب الشبكة.").foregroundColor(.white.opacity(0.8))
                }
                card {
                    Text("خصوصيتك 🔒").font(.title3.bold())
                    Text("الكيبورد ما يرسل أي شي تكتبه. الحافظة والملاحظات وحساباتك والكلمات اللي يتعلّمها للاقتراحات محفوظة في جوالك بس، وتقدر توقف «تعلّم كلماتي» أو تمسحها من 🎨. ما ينحفظ شي من خانات كلمات السر. أسماء جهات الاتصال يقرأها من النظام للاقتراحات بس وما تطلع من جوالك. الترجمة ترسل النص فقط لما تضغط «ترجم» بنفسك. الترجمة الصوتية تستخدم المايكروفون بس وأنت ضاغط 🎤، وكلامك يتحوّل لنص داخل جوالك (أو عن طريق خدمة أبل)، وما نحفظ أي تسجيل.").foregroundColor(.white.opacity(0.8))
                }
                Text("تطبيقات عُمانية").font(.footnote).foregroundColor(.white.opacity(0.6)).frame(maxWidth: .infinity)
            }
            .padding(16)
        }
        .foregroundColor(.white)
        .background(Color(red: 0.07, green: 0.04, blue: 0.18).ignoresSafeArea())
        .onOpenURL { url in
            // الكيبورد يفتح التطبيق: magickb://voice?to=en
            guard url.scheme == "magickb", url.host == "voice" else { return }
            let to = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "to" }?.value
            var code = UserDefaults.standard.string(forKey: "vlang") ?? "en"
            if let t = to, voiceLangs.contains(where: { $0.id == t }) { code = t }
            voiceTo = VoiceTarget(code: code)
        }
        .sheet(item: $voiceTo) { t in VoiceView(store: store, to: t.code) }
    }

    func card<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10, content: c)
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.08)).cornerRadius(20)
    }

    func step(_ n: String, _ t: String, _ s: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(n).font(.headline).frame(width: 32, height: 32).background(Color.white.opacity(0.15)).clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) { Text(t).font(.headline); Text(s).font(.subheadline).foregroundColor(.white.opacity(0.7)) }
        }
    }
}

/// اللغة اللي فتح عليها الكيبورد صفحة الترجمة الصوتية
struct VoiceTarget: Identifiable {
    let code: String
    var id: String { code }
}
