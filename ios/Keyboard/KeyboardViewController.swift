import UIKit

/// الكيبورد السحري — آيفون
/// حروف عربي/إنجليزي، حافظة، مفكرة، ترجمة، حساباتي، إيموجي، خطوط مزخرفة، خلفيات وأحجام.
/// ما يحفظ ولا يرسل أي شي يكتبه المستخدم — الترجمة فقط لما يضغط زر «ترجم» بنفسه.
final class KeyboardViewController: UIInputViewController {

    // MARK: - ثوابت

    static let themes: [(UInt32, UInt32, Bool, String)] = [
        (0x6A11CB, 0x2575FC, false, "بنفسجي سحري"), (0xFF512F, 0xDD2476, false, "غروب"), (0x00C6FF, 0x0072FF, false, "بحر"),
        (0x11998E, 0x38EF7D, false, "نعناع"), (0xF7971E, 0xFFD200, true, "ذهبي"), (0x0F2027, 0x2C5364, false, "ليل"),
        (0xEE9CA7, 0xFFDDE1, true, "وردي"), (0x41295A, 0x2F0743, false, "فضاء"), (0xFF9966, 0xFF5E62, false, "خوخي"),
        (0x134E5E, 0x71B280, false, "زمرد"), (0xC471F5, 0xFA71CD, false, "لافندر"), (0x232526, 0x414345, false, "أسود")]
    static let scales: [CGFloat] = [0.85, 1, 1.15, 1.3]
    static let scaleNames = ["صغير", "وسط", "كبير", "كبير جدًا"]

    let ar: [[String]] = [["ض", "ص", "ث", "ق", "ف", "غ", "ع", "ه", "خ", "ح", "ج"],
                          ["ش", "س", "ي", "ب", "ل", "ا", "ت", "ن", "م", "ك", "ط"],
                          ["ئ", "ء", "ؤ", "ر", "لا", "ى", "ة", "و", "ز", "ظ", "⌫"]]
    let ar2 = ["ذ", "د", "أ", "إ", "آ", "ـ"]
    let en: [[String]] = [["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
                          ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
                          ["⇧", "z", "x", "c", "v", "b", "n", "m", "⌫"]]
    let sym: [[String]] = [["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
                           ["@", "#", "$", "%", "&", "-", "+", "(", ")", "/"],
                           ["*", "\"", "'", ":", "؛", "!", "؟", "?", "_", "⌫"]]
    let emoji = "😀 😂 🤣 😊 😍 🥰 😘 😎 🤩 🥳 😇 🙂 😉 🤔 😅 😢 😭 😡 😴 🤗 🙏 👍 👌 👏 💪 🤝 ✌️ 👋 ❤️ 💙 💚 💛 🧡 💜 🤍 💔 🔥 ✨ 🌙 ⭐ 🌹 🌸 🌴 ☕ 🍰 🎉 🎁 🕌 📿 🤲 ✅ ❌ 💯 📍 📞 💬 🚗 🏠 💧 ☀️".components(separatedBy: " ")
    let langs: [(String, String)] = [("en", "English"), ("ar", "العربية"), ("fr", "Français"), ("es", "Español"), ("de", "Deutsch"),
                                     ("tr", "Türkçe"), ("ur", "اردو"), ("hi", "हिन्दी"), ("fa", "فارسی"), ("ru", "Русский"),
                                     ("zh-CN", "中文"), ("it", "Italiano"), ("pt", "Português"), ("id", "Indonesia"),
                                     ("bn", "বাংলা"), ("sw", "Kiswahili"), ("ja", "日本語"), ("ko", "한국어")]
    let social: [(String, String, String, String)] = [("wa", "🟢", "واتساب", "https://wa.me/"), ("ig", "📸", "إنستغرام", "https://instagram.com/"),
                                                      ("x", "✖️", "إكس", "https://x.com/"), ("tt", "🎵", "تيك توك", "https://www.tiktok.com/@"),
                                                      ("sc", "👻", "سناب", "https://snapchat.com/add/"), ("fb", "📘", "فيسبوك", "https://facebook.com/"),
                                                      ("yt", "▶️", "يوتيوب", "https://youtube.com/@"), ("web", "🌐", "موقعي", "")]
    let fontNames = ["𝐁𝐨𝐥𝐝 عريض", "𝓢𝓬𝓻𝓲𝓹𝓽 مزخرف", "𝔻𝕠𝕦𝕓𝕝𝕖 مفرّغ", "𝕱𝖗𝖆𝖐𝖙𝖚𝖗 قوطي", "𝙼𝚘𝚗𝚘 آلة كاتبة",
                     "Ⓒⓘⓡⓒⓛⓔ دوائر", "𝘐𝘵𝘢𝘭𝘪𝘤 مائل", "عـــربـــي ممدود", "عَّرَّبَّيَّ مشكّل", "꧁ إطار ملكي ꧂",
                     "★彡 نجوم 彡★", "『 أقواس 』", "♡ قلوب ♡", "𓆩 فراشة 𓆪", "⚡ برق ⚡"]

    // MARK: - الحالة

    let d = UserDefaults.standard
    var mode = 0 // 0 حروف، 1 حافظة، 2 مفكرة، 3 ترجمة، 4 حساباتي، 5 مظهر، 6 إيموجي، 7 خطوط
    var arabic = true, symbols = false, shift = false
    var undoText: String?
    var statusLabel: UILabel?
    var heightC: NSLayoutConstraint?
    let gradient = CAGradientLayer()
    let content = UIStackView()
    var delTimer: Timer?

    var theme: Int { min(max(d.integer(forKey: "theme"), 0), Self.themes.count - 1) }
    var dark: Bool { Self.themes[theme].2 }
    var fs: CGFloat { Self.scales[min(max(d.object(forKey: "fontSize") as? Int ?? 1, 0), 3)] }
    var kh: CGFloat { Self.scales[min(max(d.object(forKey: "kbHeight") as? Int ?? 1, 0), 3)] }
    var ink: UIColor { dark ? UIColor(white: 0.13, alpha: 1) : .white }
    var keyBg: UIColor { dark ? UIColor(white: 1, alpha: 0.45) : UIColor(white: 1, alpha: 0.22) }
    var fnBg: UIColor { dark ? UIColor(white: 0, alpha: 0.22) : UIColor(white: 0, alpha: 0.16) }

    // MARK: - دورة الحياة

    override func viewDidLoad() {
        super.viewDidLoad()
        arabic = d.object(forKey: "arabic") as? Bool ?? true
        view.layer.insertSublayer(gradient, at: 0)
        content.axis = .vertical
        content.spacing = 0
        content.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3),
            content.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3),
            content.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            content.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -4)])
        rebuild()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        mode = 0; symbols = false; shift = false; undoText = nil
        let kt = textDocumentProxy.keyboardType ?? .default
        if kt == .numberPad || kt == .phonePad || kt == .decimalPad || kt == .numbersAndPunctuation { symbols = true }
        rebuild()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradient.frame = view.bounds
    }

    // MARK: - البناء

    func rebuild() {
        content.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let t = Self.themes[theme]
        gradient.colors = [UIColor(hex: t.0).cgColor, UIColor(hex: t.1).cgColor]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        let total = (44 + 236 * kh).rounded()
        if heightC == nil {
            heightC = view.heightAnchor.constraint(equalToConstant: total)
            heightC?.priority = UILayoutPriority(999)
            heightC?.isActive = true
        } else { heightC?.constant = total }

        content.addArrangedSubview(toolbar())
        let body = UIStackView()
        body.axis = .vertical
        body.spacing = 0
        content.addArrangedSubview(body)
        switch mode {
        case 1: clipsPanel(body)
        case 2: notesPanel(body)
        case 3: translatePanel(body)
        case 4: socialPanel(body)
        case 5: themesPanel(body)
        case 6: emojiPanel(body)
        case 7: fontsPanel(body)
        default: keys(body)
        }
    }

    func makeButton(_ title: String, size: CGFloat, bg: UIColor, radius: CGFloat = 8) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.setTitleColor(ink, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: size)
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        b.titleLabel?.minimumScaleFactor = 0.6
        b.backgroundColor = bg
        b.layer.cornerRadius = radius
        b.tintColor = ink
        return b
    }

    func toolbar() -> UIView {
        let bar = UIStackView()
        bar.axis = .horizontal
        bar.distribution = .fillEqually
        bar.spacing = 4
        bar.semanticContentAttribute = .forceRightToLeft
        let items: [(String, Int)] = [("⌨️", 0), ("📋", 1), ("📝", 2), ("🌐", 3), ("🔗", 4), ("😊", 6), ("✍️", 7), ("🎨", 5)]
        for (icon, m) in items {
            let b = makeButton(icon, size: 19, bg: mode == m ? (dark ? UIColor(white: 0, alpha: 0.2) : UIColor(white: 1, alpha: 0.3)) : .clear)
            b.tag = m
            b.addTarget(self, action: #selector(toolTap(_:)), for: .touchUpInside)
            bar.addArrangedSubview(b)
        }
        bar.heightAnchor.constraint(equalToConstant: 40).isActive = true
        return bar
    }

    @objc func toolTap(_ b: UIButton) { UIDevice.current.playInputClick(); mode = b.tag; rebuild() }

    // MARK: - الحروف

    func keys(_ body: UIStackView) {
        let rows = symbols ? sym : (arabic ? ar : en)
        let rh = ((arabic && !symbols) ? 46 : 52) * kh
        if arabic && !symbols { body.addArrangedSubview(keyRow(ar2.map { (k: String) -> (String, CGFloat, String?) in (k, 1, nil) }, h: 34 * kh, rtl: true)) }
        for r in rows {
            let items: [(String, CGFloat, String?)] = r.map { (k: String) -> (String, CGFloat, String?) in
                if k == "⌫" { return (k, 1.3, "DEL") }
                if k == "⇧" { return (shift ? "⬆" : k, 1.3, "SHIFT") }
                return ((shift && !arabic && !symbols) ? k.uppercased() : k, 1, nil)
            }
            body.addArrangedSubview(keyRow(items, h: rh, rtl: arabic && !symbols))
        }
        var last: [(String, CGFloat, String?)] = [(symbols ? (arabic ? "أب" : "ABC") : "123", 1.3, "SYM")]
        if needsInputModeSwitchKey { last.append(("🌐", 1.1, "NEXT")) }
        last.append((arabic ? "EN" : "ع", 1.1, "LANG"))
        last.append((arabic ? "،" : ",", 1, nil))
        last.append((arabic ? "مسافة" : "space", 4, "SPACE"))
        last.append((".", 1, nil))
        last.append(("⏎", 1.5, "ENTER"))
        body.addArrangedSubview(keyRow(last, h: 52 * kh, rtl: false))
    }

    func keyRow(_ items: [(String, CGFloat, String?)], h: CGFloat, rtl: Bool) -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 4
        row.distribution = .fill
        row.alignment = .fill
        row.semanticContentAttribute = .forceLeftToRight   // مثل كيبورد الآيفون: ض من اليسار
        row.isLayoutMarginsRelativeArrangement = true
        row.layoutMargins = UIEdgeInsets(top: 3, left: 1, bottom: 3, right: 1)
        var first: UIButton?
        var firstW: CGFloat = 1
        for (label, w, action) in items {
            let isFn = action != nil && action != "SPACE"
            let size: CGFloat = (action == nil ? 21 : (label.count > 3 ? 14 : 18)) * fs
            let b = makeButton(label, size: size, bg: isFn ? fnBg : keyBg)
            b.accessibilityIdentifier = action ?? "CHAR"
            if action == "DEL" {
                b.addTarget(self, action: #selector(delDown), for: .touchDown)
                b.addTarget(self, action: #selector(delUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
            } else if action == "NEXT" {
                b.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            } else {
                b.addTarget(self, action: #selector(keyTap(_:)), for: .touchUpInside)
            }
            row.addArrangedSubview(b)
            if let f = first {
                b.widthAnchor.constraint(equalTo: f.widthAnchor, multiplier: w / firstW).isActive = true
            } else { first = b; firstW = w }
        }
        row.heightAnchor.constraint(equalToConstant: h).isActive = true
        return row
    }

    @objc func keyTap(_ b: UIButton) {
        UIDevice.current.playInputClick()
        let t = b.title(for: .normal) ?? ""
        switch b.accessibilityIdentifier {
        case "SPACE": textDocumentProxy.insertText(" ")
        case "ENTER": textDocumentProxy.insertText("\n")
        case "SYM": symbols.toggle(); rebuild()
        case "LANG": arabic.toggle(); symbols = false; shift = false; d.set(arabic, forKey: "arabic"); rebuild()
        case "SHIFT": shift.toggle(); rebuild()
        default:
            textDocumentProxy.insertText(t)
            if shift { shift = false; rebuild() }
        }
    }

    @objc func delDown() {
        UIDevice.current.playInputClick()
        textDocumentProxy.deleteBackward()
        delTimer?.invalidate()
        delTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            self?.delTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { [weak self] _ in self?.textDocumentProxy.deleteBackward() }
        }
    }

    @objc func delUp() { delTimer?.invalidate(); delTimer = nil }

    // MARK: - أدوات اللوحات

    func panel(_ body: UIStackView, _ title: String) -> UIStackView {
        let t = UILabel()
        t.text = title
        t.textColor = ink
        t.font = .boldSystemFont(ofSize: 13)
        t.textAlignment = .right
        t.numberOfLines = 1
        t.adjustsFontSizeToFitWidth = true
        body.addArrangedSubview(t)
        let sv = UIScrollView()
        sv.showsVerticalScrollIndicator = true
        let list = UIStackView()
        list.axis = .vertical
        list.spacing = 6
        list.translatesAutoresizingMaskIntoConstraints = false
        sv.addSubview(list)
        NSLayoutConstraint.activate([
            list.leadingAnchor.constraint(equalTo: sv.contentLayoutGuide.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: sv.contentLayoutGuide.trailingAnchor),
            list.topAnchor.constraint(equalTo: sv.contentLayoutGuide.topAnchor, constant: 4),
            list.bottomAnchor.constraint(equalTo: sv.contentLayoutGuide.bottomAnchor, constant: -4),
            list.widthAnchor.constraint(equalTo: sv.frameLayoutGuide.widthAnchor)])
        body.addArrangedSubview(sv)
        sv.heightAnchor.constraint(equalToConstant: 236 * kh - (body.arrangedSubviews.count > 2 ? 64 : 22)).isActive = true
        return list
    }

    func hrow(_ h: CGFloat = 40) -> UIStackView {
        let r = UIStackView()
        r.axis = .horizontal
        r.distribution = .fillEqually
        r.spacing = 6
        r.semanticContentAttribute = .forceRightToLeft
        r.heightAnchor.constraint(equalToConstant: h).isActive = true
        return r
    }

    @discardableResult
    func action(_ row: UIStackView, _ title: String, _ handler: @escaping () -> Void) -> UIButton {
        let b = makeButton(title, size: 14, bg: dark ? UIColor(white: 1, alpha: 0.45) : UIColor(white: 1, alpha: 0.2), radius: 10)
        b.addAction(UIAction { _ in UIDevice.current.playInputClick(); handler() }, for: .touchUpInside)
        row.addArrangedSubview(b)
        return b
    }

    @discardableResult
    func item(_ list: UIStackView, _ text: String, tap: @escaping () -> Void, del: (() -> Void)? = nil) -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 6
        row.semanticContentAttribute = .forceRightToLeft
        let b = UIButton(type: .system)
        b.setTitle(text, for: .normal)
        b.setTitleColor(ink, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 15)
        b.titleLabel?.numberOfLines = 2
        b.titleLabel?.lineBreakMode = .byTruncatingTail
        b.contentHorizontalAlignment = .right
        b.contentEdgeInsets = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        b.backgroundColor = dark ? UIColor(white: 1, alpha: 0.4) : UIColor(white: 1, alpha: 0.15)
        b.layer.cornerRadius = 10
        b.addAction(UIAction { _ in UIDevice.current.playInputClick(); tap() }, for: .touchUpInside)
        row.addArrangedSubview(b)
        if let del = del {
            let x = makeButton("🗑️", size: 15, bg: .clear)
            x.widthAnchor.constraint(equalToConstant: 38).isActive = true
            x.addAction(UIAction { _ in del() }, for: .touchUpInside)
            row.addArrangedSubview(x)
        }
        list.addArrangedSubview(row)
        return row
    }

    func hint(_ list: UIStackView, _ text: String) {
        let l = UILabel()
        l.text = text
        l.textColor = dark ? UIColor(white: 0.13, alpha: 0.7) : UIColor(white: 1, alpha: 0.85)
        l.font = .systemFont(ofSize: 13)
        l.textAlignment = .center
        l.numberOfLines = 0
        list.addArrangedSubview(l)
    }

    func insert(_ s: String) { textDocumentProxy.insertText(s) }

    func fieldText() -> String {
        (textDocumentProxy.documentContextBeforeInput ?? "") + (textDocumentProxy.documentContextAfterInput ?? "")
    }

    func replaceField(_ s: String) {
        let after = textDocumentProxy.documentContextAfterInput ?? ""
        if !after.isEmpty { textDocumentProxy.adjustTextPosition(byCharacterOffset: after.count) }
        var n = (textDocumentProxy.documentContextBeforeInput ?? "").count
        while n > 0 { textDocumentProxy.deleteBackward(); n -= 1 }
        textDocumentProxy.insertText(s)
    }

    func arr(_ key: String) -> [String] { d.stringArray(forKey: key) ?? [] }

    func pushFront(_ key: String, _ text: String, max: Int) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        var a = arr(key).filter { $0 != t }
        a.insert(t, at: 0)
        d.set(Array(a.prefix(max)), forKey: key)
    }

    func removeAt(_ key: String, _ i: Int) {
        var a = arr(key)
        if i < a.count { a.remove(at: i) }
        d.set(a, forKey: key)
    }

    var isSecure: Bool { textDocumentProxy.isSecureTextEntry ?? false }

    func needFullAccess(_ list: UIStackView) {
        hint(list, "هذي الميزة تحتاج «السماح بالوصول الكامل» 🔓\nالإعدادات ← عام ← لوحة المفاتيح ← لوحات المفاتيح ← الكيبورد السحري")
    }

    // MARK: - الحافظة

    func clipsPanel(_ body: UIStackView) {
        if hasFullAccess, !isSecure {
            let pb = UIPasteboard.general
            if pb.changeCount != d.integer(forKey: "pbCount") {
                d.set(pb.changeCount, forKey: "pbCount")
                if let s = pb.string, s.count < 5000 { pushFront("clips", s, max: 40) }
            }
        }
        let acts = hrow()
        body.addArrangedSubview(acts)
        action(acts, "➕ احفظ النص المكتوب") { [weak self] in guard let self = self, !self.isSecure else { return }; self.pushFront("clips", self.fieldText(), max: 40); self.rebuild() }
        action(acts, "🗑️ مسح الكل") { [weak self] in self?.d.set([String](), forKey: "clips"); self?.rebuild() }
        let list = panel(body, "📋 الحافظة — اضغط للإدراج")
        if !hasFullAccess { needFullAccess(list) }
        let a = arr("clips")
        if a.isEmpty && hasFullAccess { hint(list, "انسخ أي نص، وافتح الحافظة هنا، وبيتحفظ تلقائيًا ✨") }
        for (i, s) in a.enumerated() {
            item(list, s, tap: { [weak self] in self?.insert(s) }, del: { [weak self] in self?.removeAt("clips", i); self?.rebuild() })
        }
    }

    // MARK: - المفكرة

    func notesPanel(_ body: UIStackView) {
        let acts = hrow()
        body.addArrangedSubview(acts)
        action(acts, "➕ احفظ النص كملاحظة") { [weak self] in guard let self = self, !self.isSecure else { return }; self.pushFront("notes", self.fieldText(), max: 200); self.rebuild() }
        let list = panel(body, "📝 ملاحظاتي — اضغط للإدراج")
        let a = arr("notes")
        if a.isEmpty { hint(list, "اكتب ملاحظتك في أي مكان، واضغط «احفظ النص كملاحظة» 📝") }
        for (i, s) in a.enumerated() {
            item(list, s, tap: { [weak self] in self?.insert(s) }, del: { [weak self] in self?.removeAt("notes", i); self?.rebuild() })
        }
    }

    // MARK: - الترجمة

    func translatePanel(_ body: UIStackView) {
        let target = d.string(forKey: "tlang") ?? "en"
        let acts = hrow()
        body.addArrangedSubview(acts)
        action(acts, "🌍 ترجم النص المكتوب") { [weak self] in self?.doTranslate(target) }
        let u = action(acts, "↩️ تراجع") { [weak self] in
            guard let self = self, let o = self.undoText else { return }
            self.replaceField(o); self.undoText = nil; self.statusLabel?.text = "رجّعنا النص الأصلي ✅"
        }
        u.alpha = undoText == nil ? 0.5 : 1
        let st = UILabel()
        st.text = hasFullAccess ? "اكتب رسالتك، اختر اللغة، واضغط «ترجم» 🌍" : "الترجمة تحتاج «السماح بالوصول الكامل» 🔓"
        st.textColor = ink
        st.font = .systemFont(ofSize: 13)
        st.textAlignment = .center
        body.addArrangedSubview(st)
        statusLabel = st
        let list = panel(body, "ترجم إلى:")
        var row: UIStackView?
        for (i, l) in langs.enumerated() {
            if i % 3 == 0 { row = hrow(); list.addArrangedSubview(row!) }
            let b = action(row!, (l.0 == target ? "✓ " : "") + l.1) { [weak self] in self?.d.set(l.0, forKey: "tlang"); self?.rebuild() }
            if l.0 == target { b.backgroundColor = dark ? UIColor(white: 1, alpha: 0.7) : UIColor(white: 1, alpha: 0.42) }
        }
    }

    func doTranslate(_ target: String) {
        guard hasFullAccess else { statusLabel?.text = "فعّل «السماح بالوصول الكامل» أول 🔓"; return }
        let text = fieldText().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { statusLabel?.text = "اكتب شي أول ✍️"; return }
        guard !isSecure else { statusLabel?.text = "ما نترجم كلمات السر 🔒"; return }
        statusLabel?.text = "جاري الترجمة… ⏳"
        let src = text.range(of: "[\\u0600-\\u06FF]", options: .regularExpression) != nil ? "ar" : "en"
        let from = src == target ? (src == "ar" ? "en" : "ar") : src
        var comps = URLComponents(string: "https://api.mymemory.translated.net/get")!
        comps.queryItems = [URLQueryItem(name: "q", value: String(text.prefix(480))), URLQueryItem(name: "langpair", value: from + "|" + target)]
        guard let url = comps.url else { return }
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
                if let o = out, !o.isEmpty {
                    self.undoText = text
                    self.replaceField(o)
                    if self.mode == 3 { self.rebuild(); self.statusLabel?.text = "تمت الترجمة ✅" }
                } else { self.statusLabel?.text = msg }
            }
        }.resume()
    }

    // MARK: - حساباتي

    func link(_ s: (String, String, String, String), _ val: String) -> String {
        if val.hasPrefix("http") { return val }
        var v = val.replacingOccurrences(of: "@", with: "").trimmingCharacters(in: .whitespaces)
        if s.0 == "wa" { v = v.filter { $0.isNumber } }
        if s.0 == "web" { return "https://" + v }
        return s.3 + v
    }

    func socialPanel(_ body: UIStackView) {
        let links = d.dictionary(forKey: "links") as? [String: String] ?? [:]
        let list = panel(body, "🔗 حساباتي — اضغط لإرسال رابطك")
        var row: UIStackView?
        var n = 0
        for s in social {
            guard let v = links[s.0], !v.isEmpty else { continue }
            if n % 2 == 0 { row = hrow(); list.addArrangedSubview(row!) }
            n += 1
            let url = link(s, v)
            action(row!, s.1 + " " + s.2) { [weak self] in self?.insert(url) }
        }
        if n % 2 == 1, let r = row { r.addArrangedSubview(UIView()) }
        if n == 0 { hint(list, "ما أضفت حساباتك للحين 👇") }
        hint(list, "لإضافة حساب: اكتب اسم المستخدم أو الرقم في أي خانة، واختر وين تحفظه:")
        var r2: UIStackView?
        for (i, s) in social.enumerated() {
            if i % 4 == 0 { r2 = hrow(); list.addArrangedSubview(r2!) }
            action(r2!, "💾 " + s.1) { [weak self] in
                guard let self = self else { return }
                let t = self.fieldText().trimmingCharacters(in: .whitespacesAndNewlines)
                guard !t.isEmpty, !self.isSecure else { return }
                var L = self.d.dictionary(forKey: "links") as? [String: String] ?? [:]
                L[s.0] = t
                self.d.set(L, forKey: "links")
                self.replaceField("")
                self.rebuild()
            }
        }
        let clr = hrow()
        list.addArrangedSubview(clr)
        action(clr, "🗑️ مسح حساباتي") { [weak self] in self?.d.removeObject(forKey: "links"); self?.rebuild() }
    }

    // MARK: - المظهر

    func sizeRow(_ list: UIStackView, _ title: String, _ key: String) {
        hint(list, title)
        let row = hrow()
        list.addArrangedSubview(row)
        let cur = d.object(forKey: key) as? Int ?? 1
        for i in 0..<4 {
            let b = action(row, (i == cur ? "✓ " : "") + Self.scaleNames[i]) { [weak self] in self?.d.set(i, forKey: key); self?.rebuild() }
            if i == cur { b.backgroundColor = dark ? UIColor(white: 1, alpha: 0.7) : UIColor(white: 1, alpha: 0.42) }
        }
    }

    func themesPanel(_ body: UIStackView) {
        let list = panel(body, "🎨 المظهر")
        sizeRow(list, "🔠 حجم الخط", "fontSize")
        sizeRow(list, "📏 حجم الكيبورد", "kbHeight")
        hint(list, "الخلفيات")
        var row: UIStackView?
        for (i, t) in Self.themes.enumerated() {
            if i % 3 == 0 { row = hrow(48); list.addArrangedSubview(row!) }
            let b = GradientButton(c1: UIColor(hex: t.0), c2: UIColor(hex: t.1))
            b.setTitle((i == theme ? "✓ " : "") + t.3, for: .normal)
            b.setTitleColor(t.2 ? UIColor(white: 0.13, alpha: 1) : .white, for: .normal)
            b.titleLabel?.font = .boldSystemFont(ofSize: 14)
            b.layer.cornerRadius = 12
            b.clipsToBounds = true
            if i == theme { b.layer.borderWidth = 3; b.layer.borderColor = UIColor.white.cgColor }
            b.addAction(UIAction { [weak self] _ in self?.d.set(i, forKey: "theme"); self?.rebuild() }, for: .touchUpInside)
            row!.addArrangedSubview(b)
        }
    }

    // MARK: - الإيموجي

    func emojiPanel(_ body: UIStackView) {
        let list = panel(body, "😊 إيموجي")
        var row: UIStackView?
        for (i, e) in emoji.enumerated() {
            if i % 8 == 0 { row = UIStackView(); row!.axis = .horizontal; row!.distribution = .fillEqually; row!.heightAnchor.constraint(equalToConstant: 42).isActive = true; list.addArrangedSubview(row!) }
            let b = makeButton(e, size: 26, bg: .clear)
            b.addAction(UIAction { [weak self] _ in UIDevice.current.playInputClick(); self?.insert(e) }, for: .touchUpInside)
            row!.addArrangedSubview(b)
        }
        if let r = row { while r.arrangedSubviews.count < 8 { r.addArrangedSubview(UIView()) } }
        let acts = hrow()
        list.addArrangedSubview(acts)
        action(acts, "⌫ حذف") { [weak self] in self?.textDocumentProxy.deleteBackward() }
        action(acts, "مسافة") { [weak self] in self?.insert(" ") }
    }

    // MARK: - الخطوط المزخرفة

    func fontsPanel(_ body: UIStackView) {
        let cur = fieldText()
        let trimmed = cur.trimmingCharacters(in: .whitespacesAndNewlines)
        let sample = trimmed.isEmpty ? "سالم Salem 2026" : (cur.count > 40 ? String(cur.prefix(40)) + "…" : cur)
        let acts = hrow()
        body.addArrangedSubview(acts)
        let u = action(acts, "↩️ تراجع") { [weak self] in
            guard let self = self, let o = self.undoText else { return }
            self.replaceField(o); self.undoText = nil; self.rebuild()
        }
        u.alpha = undoText == nil ? 0.5 : 1
        let list = panel(body, "✍️ اكتب، واختر الخط — يتحوّل النص المكتوب كله")
        for i in 0..<fontNames.count {
            item(list, fontNames[i] + "   ·   " + Styler.styled(i, sample), tap: { [weak self] in
                guard let self = self else { return }
                let t = self.fieldText()
                guard !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !self.isSecure else { return }
                self.undoText = t
                self.replaceField(Styler.styled(i, t))
                self.rebuild()
            })
        }
    }
}

// MARK: - مساعدات

final class GradientButton: UIButton {
    private let g = CAGradientLayer()
    init(c1: UIColor, c2: UIColor) {
        super.init(frame: .zero)
        g.colors = [c1.cgColor, c2.cgColor]
        g.startPoint = CGPoint(x: 0, y: 0)
        g.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(g, at: 0)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func layoutSubviews() { super.layoutSubviews(); g.frame = bounds }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

enum Styler {
    static func mapLatin(_ s: String, _ A: UInt32, _ a: UInt32, _ d: UInt32, _ exc: [Character: UInt32] = [:]) -> String {
        var out = String.UnicodeScalarView()
        for u in s.unicodeScalars {
            var o = u
            let ch = Character(u)
            if let e = exc[ch], let sc = Unicode.Scalar(e) { o = sc }
            else if u.value >= 65 && u.value <= 90 && A > 0, let sc = Unicode.Scalar(A + u.value - 65) { o = sc }
            else if u.value >= 97 && u.value <= 122 && a > 0, let sc = Unicode.Scalar(a + u.value - 97) { o = sc }
            else if u.value >= 48 && u.value <= 57 && d > 0, let sc = Unicode.Scalar(d + u.value - 48) { o = sc }
            out.append(o)
        }
        return String(out)
    }

    static func isArLetter(_ c: Character) -> Bool {
        guard let v = c.unicodeScalars.first?.value, c.unicodeScalars.count == 1 else { return false }
        return v >= 0x0621 && v <= 0x064A
    }

    static func joinsNext(_ c: Character) -> Bool { isArLetter(c) && !"اأإآدذرزوؤءةى".contains(c) }

    static func styled(_ st: Int, _ s: String) -> String {
        switch st {
        case 0: return mapLatin(s, 0x1D400, 0x1D41A, 0x1D7CE)
        case 1: return mapLatin(s, 0x1D4D0, 0x1D4EA, 0x1D7CE)
        case 2: return mapLatin(s, 0x1D538, 0x1D552, 0x1D7D8, ["C": 0x2102, "H": 0x210D, "N": 0x2115, "P": 0x2119, "Q": 0x211A, "R": 0x211D, "Z": 0x2124])
        case 3: return mapLatin(s, 0x1D56C, 0x1D586, 0x1D7CE)
        case 4: return mapLatin(s, 0x1D670, 0x1D68A, 0x1D7F6)
        case 5: return mapLatin(s, 0x24B6, 0x24D0, 0, ["0": 0x24EA, "1": 0x2460, "2": 0x2461, "3": 0x2462, "4": 0x2463, "5": 0x2464, "6": 0x2465, "7": 0x2466, "8": 0x2467, "9": 0x2468])
        case 6: return mapLatin(s, 0x1D434, 0x1D44E, 0, ["h": 0x210E])
        case 7:
            let chars = Array(s)
            var out = ""
            for (i, c) in chars.enumerated() {
                out.append(c)
                if joinsNext(c), i + 1 < chars.count, isArLetter(chars[i + 1]) { out += "ـــ" }
            }
            return out
        case 8:
            var out = ""
            for c in s {
                out.append(c)
                if isArLetter(c) && c != "ء" { out += "\u{064E}\u{0651}" }
            }
            return out
        case 9: return "꧁ " + s + " ꧂"
        case 10: return "★彡 " + s + " 彡★"
        case 11: return "『 " + s + " 』"
        case 12: return "♡ " + s + " ♡"
        case 13: return "𓆩 " + s + " 𓆪"
        case 14: return "⚡ " + s + " ⚡"
        default: return s
        }
    }
}
