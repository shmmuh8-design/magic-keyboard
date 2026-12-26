import SwiftUI
import UIKit

@main
struct MagicKeyboardApp: App {
    var body: some Scene {
        WindowGroup { ContentView().environment(\.layoutDirection, .rightToLeft) }
    }
}

struct ContentView: View {
    @State private var test = ""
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
                    Text("جرّبه هنا 👇").font(.title3.bold())
                    TextEditor(text: $test).frame(minHeight: 110).padding(6).background(Color.black.opacity(0.25)).cornerRadius(12)
                }
                card {
                    Text("الجديد في 1.1 ✨").font(.title3.bold())
                    Text("• شريط اقتراحات فوق الحروف: يكمّل الكلمة، ويطلع أسماء جهات الاتصال، ويتعلّم كلماتك.\n• معاينة الحرف وأنت تكتب، واللمسة بين حرفين تروح لأقرب حرف.\n• اسحب على المسافة يمين ويسار عشان تحرك المؤشر.\n• مسافتين ورا بعض = نقطة، وحرف كبير تلقائي بالإنجليزي.\n• امسك ⌫ وبعد ثانية يمسح كلمة كلمة.").foregroundColor(.white.opacity(0.8))
                    Text("اضغط ✨ فوق الكيبورد للأدوات: 📋 الحافظة · 📝 المفكرة · 💬 ردود سريعة · 👥 الأسماء · 🧮 الحاسبة · 📅 التاريخ (ميلادي وهجري) · 🌐 الترجمة · 🔗 حساباتي · 😊 إيموجي · ✍️ الخطوط · 🎨 المظهر").foregroundColor(.white.opacity(0.8))
                    Text("حساباتي: اكتب اسم المستخدم في أي خانة، وافتح 🔗 واضغط 💾 جنب الشبكة.").foregroundColor(.white.opacity(0.8))
                }
                card {
                    Text("خصوصيتك 🔒").font(.title3.bold())
                    Text("الكيبورد ما يرسل أي شي تكتبه. الحافظة والملاحظات وحساباتك والكلمات اللي يتعلّمها للاقتراحات محفوظة في جوالك بس، وتقدر توقف «تعلّم كلماتي» أو تمسحها من 🎨. ما ينحفظ شي من خانات كلمات السر. أسماء جهات الاتصال يقرأها من النظام للاقتراحات بس وما تطلع من جوالك. الترجمة ترسل النص فقط لما تضغط «ترجم» بنفسك.").foregroundColor(.white.opacity(0.8))
                }
                Text("تطبيقات عُمانية").font(.footnote).foregroundColor(.white.opacity(0.6)).frame(maxWidth: .infinity)
            }
            .padding(16)
        }
        .foregroundColor(.white)
        .background(Color(red: 0.07, green: 0.04, blue: 0.18).ignoresSafeArea())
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
