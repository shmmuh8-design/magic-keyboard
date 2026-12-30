import UIKit
import StoreKit

/// الكيبورد السحري — آيفون
/// حروف عربي/إنجليزي مع اقتراحات وأسماء، حافظة، مفكرة، ردود سريعة، حاسبة، تاريخ، ترجمة، حساباتي، إيموجي، خطوط، خلفيات.
/// ما يرسل أي شي يكتبه المستخدم — الترجمة فقط لما يضغط «ترجم» بنفسه. الكلمات المتعلَّمة محفوظة في الجوال بس، وتنطفي من المظهر.
final class KeyboardViewController: UIInputViewController {

    // MARK: - ثوابت

    static let themes: [(UInt32, UInt32, Bool, String)] = [
        (0x6A11CB, 0x2575FC, false, "بنفسجي سحري"), (0xFF512F, 0xDD2476, false, "غروب"), (0x00C6FF, 0x0072FF, false, "بحر"),
        (0x11998E, 0x38EF7D, false, "نعناع"), (0xF7971E, 0xFFD200, true, "ذهبي"), (0x0F2027, 0x2C5364, false, "ليل"),
        (0xEE9CA7, 0xFFDDE1, true, "وردي"), (0x41295A, 0x2F0743, false, "فضاء"), (0xFF9966, 0xFF5E62, false, "خوخي"),
        (0x134E5E, 0x71B280, false, "زمرد"), (0xC471F5, 0xFA71CD, false, "لافندر"), (0x232526, 0x414345, false, "أسود"),
        (0x5C0F1E, 0x9B1B30, false, "عنابي"),
        (0x3B0D18, 0x7A2C3E, false, "عنابي ملكي"),
        (0x3E2723, 0x8D6E63, false, "قهوة"),
        (0xF5E6CA, 0xE8D3A8, true, "لبان"),
        (0xC9A26B, 0xEED9B1, true, "رمل"),
        (0x0B3D2E, 0x2E7D32, false, "الجبل الأخضر"),
        (0x00838F, 0x4DD0E1, false, "فيروزي"),
        (0x0F1C3F, 0x1E3A8A, false, "كحلي"),
        (0xFF6F61, 0xFFA07A, false, "مرجاني"),
        (0xBDC3C7, 0xECF0F1, true, "فضي"),
        (0xECECEF, 0xD3D4D9, true, "أبيض"),
        (0x1A1A40, 0x4B3B8F, false, "ليلة رمضان")]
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
    let quickDefaults = ["السلام عليكم ورحمة الله وبركاته", "وعليكم السلام ورحمة الله وبركاته", "إن شاء الله", "ما شاء الله تبارك الله",
                         "جزاك الله خير", "مشكور ما قصرت 🌹", "تمام ✅", "في الطريق 🚗", "بتصل فيك بعد شوي 📞", "الحين مشغول، بكلمك بعدين",
                         "مبروك 🎉", "الله يعافيك", "صباح الخير ☀️", "مساء الخير 🌙", "تصبح على خير 🌙", "وين موقعك؟ 📍"]
    // المربعات في قائمة الأدوات: (أيقونة، الاسم، رقم الوضع)
    let tools: [(String, String, Int)] = [("⌨️", "الحروف", 0), ("📋", "الحافظة", 1), ("📝", "المفكرة", 2), ("💬", "ردود سريعة", 11),
                                          ("👥", "الأسماء", 10), ("🧮", "الحاسبة", 8), ("📅", "التاريخ", 9), ("🌐", "الترجمة", 3),
                                          ("🔗", "حساباتي", 4), ("😊", "إيموجي", 6), ("✍️", "الخطوط", 7), ("🎨", "المظهر", 5)]
    let fontNames = ["𝐁𝐨𝐥𝐝 عريض", "𝓢𝓬𝓻𝓲𝓹𝓽 مزخرف", "𝔻𝕠𝕦𝕓𝕝𝕖 مفرّغ", "𝕱𝖗𝖆𝖐𝖙𝖚𝖗 قوطي", "𝙼𝚘𝚗𝚘 آلة كاتبة",
                     "Ⓒⓘⓡⓒⓛⓔ دوائر", "𝘐𝘵𝘢𝘭𝘪𝘤 مائل", "عـــربـــي ممدود", "عَّرَّبَّيَّ مشكّل", "꧁ إطار ملكي ꧂",
                     "★彡 نجوم 彡★", "『 أقواس 』", "♡ قلوب ♡", "𓆩 فراشة 𓆪", "⚡ برق ⚡"]

    // MARK: - الحالة

    let d = UserDefaults.standard
    var mode = 0 // 0 حروف، 1 حافظة، 2 مفكرة، 3 ترجمة، 4 حساباتي، 5 مظهر، 6 إيموجي، 7 خطوط، 8 حاسبة، 9 تاريخ، 10 أسماء، 11 ردود، 99 الأدوات
    var arabic = true, symbols = false, shift = false
    var undoText: String?
    var statusLabel: UILabel?
    var pendingVoice: String?
    static let voiceType = "com.salemaljabri.magickb.voice"
    var heightC: NSLayoutConstraint?
    let gradient = CAGradientLayer()
    let content = UIStackView()
    var delTimer: Timer?
    var delTicks = 0
    var charButtons: [UIButton] = []
    var shiftButton: UIButton?
    var sugButtons: [UIButton] = []
    var suggestions: [String] = []
    var lexNames: [String] = []
    var lexShortcuts: [String: String] = [:]
    var lastSpace = Date.distantPast
    var autoShifted = false
    var calcExpr = ""
    var calcLabel: UILabel?
    var panX: CGFloat = 0
    let preview = UILabel()
    let haptic = UIImpactFeedbackGenerator(style: .light)

    static let proID = "com.salemaljabri.magickeyboard.pro"
    static let freeThemes = 8   // أول 8 خلفيات مجانية، والباقي Pro
    var pro: Bool { d.bool(forKey: "pro") }
    func locked(_ m: Int) -> Bool { !pro && (m == 3 || m == 7) }
    var theme: Int {
        let i = min(max(d.integer(forKey: "theme"), 0), Self.themes.count - 1)
        return (!pro && i >= Self.freeThemes) ? 0 : i
    }
    var dark: Bool { Self.themes[theme].2 }
    var fs: CGFloat { Self.scales[min(max(d.object(forKey: "fontSize") as? Int ?? 1, 0), 3)] }
    var kh: CGFloat { Self.scales[min(max(d.object(forKey: "kbHeight") as? Int ?? 1, 0), 3)] }
    var ink: UIColor { dark ? UIColor(white: 0.13, alpha: 1) : .white }
    var keyBg: UIColor { dark ? UIColor(white: 1, alpha: 0.45) : UIColor(white: 1, alpha: 0.22) }
    var fnBg: UIColor { dark ? UIColor(white: 0, alpha: 0.22) : UIColor(white: 0, alpha: 0.16) }
    var learnOn: Bool { d.object(forKey: "learn") as? Bool ?? true }
    var hapticOn: Bool { d.object(forKey: "haptic") as? Bool ?? true }
    var sugOn: Bool { d.object(forKey: "suggest") as? Bool ?? true }

    // MARK: - دورة الحياة

    override func viewDidLoad() {
        super.viewDidLoad()
        let iv = KBInputView(frame: .zero, inputViewStyle: .keyboard)
        iv.allowsSelfSizing = true
        inputView = iv
        arabic = d.object(forKey: "arabic") as? Bool ?? true
        preview.textAlignment = .center
        preview.layer.cornerRadius = 10
        preview.clipsToBounds = true
        preview.isHidden = true
        preview.isUserInteractionEnabled = false
        loadLexicon()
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
        view.addSubview(preview)
        rebuild()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        if mode == 0 { autoShift(); updateSuggestions() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        mode = 0; symbols = false; shift = false; undoText = nil
        let kt = textDocumentProxy.keyboardType ?? .default
        if kt == .numberPad || kt == .phonePad || kt == .decimalPad || kt == .numbersAndPunctuation { symbols = true }
        if hasFullAccess && hapticOn { haptic.prepare() }
        checkPro()
        pickVoiceResult()
        rebuild()
        autoShift()
        updateSuggestions()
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

        preview.isHidden = true
        charButtons = []; sugButtons = []; shiftButton = nil
        content.addArrangedSubview(topBar())
        let body = UIStackView()
        body.axis = .vertical
        body.spacing = 0
        content.addArrangedSubview(body)
        if locked(mode) { mode = 98 }
        switch mode {
        case 98: proPanel(body)
        case 1: clipsPanel(body)
        case 2: notesPanel(body)
        case 3: translatePanel(body)
        case 4: socialPanel(body)
        case 5: themesPanel(body)
        case 6: emojiPanel(body)
        case 7: fontsPanel(body)
        case 8: calcPanel(body)
        case 9: datePanel(body)
        case 10: namesPanel(body)
        case 11: quickPanel(body)
        case 99: toolsMenu(body)
        default: keys(body)
        }
        if mode == 0 { updateSuggestions() }
    }

    func tick() {
        UIDevice.current.playInputClick()
        if hasFullAccess && hapticOn { haptic.impactOccurred(intensity: 0.6) }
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

    /// الشريط العلوي: في الحروف = زر الأدوات + الاقتراحات، وفي اللوحات = رجوع للحروف + الأدوات
    func topBar() -> UIView {
        let bar = UIStackView()
        bar.axis = .horizontal
        bar.spacing = 4
        bar.semanticContentAttribute = .forceRightToLeft
        bar.heightAnchor.constraint(equalToConstant: 40).isActive = true
        let sel = dark ? UIColor(white: 0, alpha: 0.2) : UIColor(white: 1, alpha: 0.3)
        let menu = makeButton("✨", size: 20, bg: mode == 99 ? sel : .clear)
        menu.accessibilityLabel = "الأدوات"
        menu.widthAnchor.constraint(equalToConstant: 46).isActive = true
        menu.addAction(UIAction { [weak self] _ in guard let self = self else { return }; self.tick(); self.mode = self.mode == 99 ? 0 : 99; self.rebuild() }, for: .touchUpInside)
        bar.addArrangedSubview(menu)
        if mode == 0 {
            let sv = UIStackView()
            sv.axis = .horizontal
            sv.distribution = .fillEqually
            sv.spacing = 2
            sv.semanticContentAttribute = arabic ? .forceRightToLeft : .forceLeftToRight
            for i in 0..<3 {
                let b = makeButton("", size: 16 * fs, bg: .clear)
                b.titleLabel?.lineBreakMode = .byTruncatingTail
                b.tag = i
                b.addTarget(self, action: #selector(sugTap(_:)), for: .touchUpInside)
                sv.addArrangedSubview(b)
                sugButtons.append(b)
            }
            bar.addArrangedSubview(sv)
        } else {
            let back = makeButton("⌨️", size: 19, bg: .clear)
            back.accessibilityLabel = "الحروف"
            back.widthAnchor.constraint(equalToConstant: 46).isActive = true
            back.addAction(UIAction { [weak self] _ in self?.tick(); self?.mode = 0; self?.rebuild() }, for: .touchUpInside)
            bar.addArrangedSubview(back)
            let t = UILabel()
            t.text = mode == 98 ? "⭐ Pro" : (tools.first(where: { $0.2 == mode }).map { $0.0 + " " + $0.1 } ?? "✨ الأدوات")
            t.textColor = ink
            t.font = .boldSystemFont(ofSize: 15)
            t.textAlignment = .right
            bar.addArrangedSubview(t)
        }
        return bar
    }

    // MARK: - الأدوات

    func toolsMenu(_ body: UIStackView) {
        let rowH = (236 * kh - 12) / 3
        for r in 0..<3 {
            let row = hrow(rowH - 6)
            row.isLayoutMarginsRelativeArrangement = true
            row.layoutMargins = UIEdgeInsets(top: 3, left: 4, bottom: 3, right: 4)
            body.addArrangedSubview(row)
            for c in 0..<4 {
                let t = tools[r * 4 + c]
                let lk = locked(t.2)
                let b = makeButton((lk ? "🔒" : t.0) + "\n" + t.1, size: 13, bg: dark ? UIColor(white: 1, alpha: 0.45) : UIColor(white: 1, alpha: 0.18), radius: 14)
                b.titleLabel?.numberOfLines = 2
                b.titleLabel?.textAlignment = .center
                b.titleLabel?.font = .boldSystemFont(ofSize: 13 * min(fs, 1.15))
                b.addAction(UIAction { [weak self] _ in self?.tick(); self?.mode = lk ? 98 : t.2; self?.rebuild() }, for: .touchUpInside)
                row.addArrangedSubview(b)
            }
        }
    }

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
        let row = KeyRow()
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
            if action == nil {
                charButtons.append(b)
                b.addTarget(self, action: #selector(keyDown(_:)), for: .touchDown)
                b.addTarget(self, action: #selector(keyCancel), for: [.touchUpOutside, .touchCancel, .touchDragExit])
            }
            if action == "SHIFT" { shiftButton = b }
            if action == "SPACE" {
                let pan = UIPanGestureRecognizer(target: self, action: #selector(spacePan(_:)))
                b.addGestureRecognizer(pan)
            }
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
        tick()
        preview.isHidden = true
        let t = b.title(for: .normal) ?? ""
        switch b.accessibilityIdentifier {
        case "SPACE": spaceKey()
        case "ENTER": learnLastWord(); textDocumentProxy.insertText("\n")
        case "SYM": symbols.toggle(); rebuild()
        case "LANG": arabic.toggle(); symbols = false; shift = false; d.set(arabic, forKey: "arabic"); rebuild(); autoShift()
        case "SHIFT": shift.toggle(); autoShifted = false; refreshCase()
        default:
            if ".,،؟?!؛:".contains(t) { learnLastWord() }
            // نقطة/فاصلة بعد مسافة: نلزقها بالكلمة
            if ".,،؟?!".contains(t), let bf = textDocumentProxy.documentContextBeforeInput, bf.hasSuffix(" "), bf.count > 1 {
                textDocumentProxy.deleteBackward(); textDocumentProxy.insertText(t + " ")
            } else { textDocumentProxy.insertText(t) }
            if shift { shift = false; autoShifted = false; refreshCase() }
        }
        if mode == 0 { autoShift(); updateSuggestions() }
    }

    /// معاينة الحرف فوق الزر أول ما ينلمس
    @objc func keyDown(_ b: UIButton) {
        guard let t = b.title(for: .normal), !t.isEmpty else { return }
        let f = b.convert(b.bounds, to: view)
        let w = max(f.width + 18, 46), h = f.height + 14
        preview.text = t
        preview.font = .systemFont(ofSize: 30 * fs, weight: .medium)
        preview.textColor = UIColor(white: 0.1, alpha: 1)
        preview.backgroundColor = UIColor(white: 1, alpha: 0.97)
        var x = f.midX - w / 2
        x = min(max(x, 2), view.bounds.width - w - 2)
        preview.frame = CGRect(x: x, y: max(f.minY - h + 4, 0), width: w, height: h)
        view.bringSubviewToFront(preview)
        preview.isHidden = false
    }

    @objc func keyCancel() { preview.isHidden = true }

    func spaceKey() {
        let bf = textDocumentProxy.documentContextBeforeInput ?? ""
        // مسافتين ورا بعض = نقطة
        if Date().timeIntervalSince(lastSpace) < 0.9, bf.hasSuffix(" "), let p = bf.dropLast().last, p.isLetter || p.isNumber {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            lastSpace = .distantPast
            return
        }
        // اختصارات النظام (استبدال النص في إعدادات الآيفون)
        let w = currentWord()
        if let full = lexShortcuts[w], !w.isEmpty {
            for _ in 0..<w.count { textDocumentProxy.deleteBackward() }
            textDocumentProxy.insertText(full)
        } else { learnLastWord() }
        textDocumentProxy.insertText(" ")
        lastSpace = Date()
    }

    /// اسحب على المسافة يمين ويسار عشان تحرك المؤشر
    @objc func spacePan(_ g: UIPanGestureRecognizer) {
        switch g.state {
        case .began: panX = 0
        case .changed:
            let dx = g.translation(in: view).x - panX
            let step: CGFloat = 11
            if abs(dx) >= step {
                let n = Int(dx / step)
                textDocumentProxy.adjustTextPosition(byCharacterOffset: arabic ? -n : n)
                panX += CGFloat(n) * step
                UIDevice.current.playInputClick()
            }
        default: updateSuggestions()
        }
    }

    func refreshCase() {
        guard !arabic, !symbols else { return }
        for b in charButtons {
            let t = b.title(for: .normal) ?? ""
            UIView.performWithoutAnimation { b.setTitle(shift ? t.uppercased() : t.lowercased(), for: .normal); b.layoutIfNeeded() }
        }
        UIView.performWithoutAnimation { shiftButton?.setTitle(shift ? "⬆" : "⇧", for: .normal) }
    }

    /// حرف كبير تلقائي في بداية الجملة (إنجليزي)
    func autoShift() {
        guard mode == 0, !arabic, !symbols else { return }
        let ac = textDocumentProxy.autocapitalizationType ?? .sentences
        guard ac != UITextAutocapitalizationType.none else { return }
        let bf = textDocumentProxy.documentContextBeforeInput ?? ""
        let trimmed = bf.trimmingCharacters(in: .whitespaces)
        let want = bf.isEmpty || bf.hasSuffix("\n") || ((bf.hasSuffix(" ")) && (trimmed.hasSuffix(".") || trimmed.hasSuffix("!") || trimmed.hasSuffix("?")))
        if want && !shift { shift = true; autoShifted = true; refreshCase() }
        else if !want && shift && autoShifted { shift = false; autoShifted = false; refreshCase() }
    }

    @objc func delDown() {
        tick()
        textDocumentProxy.deleteBackward()
        delTicks = 0
        delTimer?.invalidate()
        delTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            self?.delTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                self.delTicks += 1
                if self.delTicks > 14 { self.deleteWord() } else { self.textDocumentProxy.deleteBackward() }
            }
        }
    }

    @objc func delUp() { delTimer?.invalidate(); delTimer = nil; if mode == 0 { autoShift(); updateSuggestions() } }

    func deleteWord() {
        let bf = textDocumentProxy.documentContextBeforeInput ?? ""
        guard !bf.isEmpty else { return }
        var n = 0
        var seen = false
        for c in bf.reversed() {
            if c.isWhitespace || c.isPunctuation { if seen { break } } else { seen = true }
            n += 1
        }
        for _ in 0..<max(n, 1) { textDocumentProxy.deleteBackward() }
    }

    // MARK: - الاقتراحات والأسماء

    func loadLexicon() {
        requestSupplementaryLexicon { [weak self] lex in
            var names = Set<String>()
            var cuts: [String: String] = [:]
            for e in lex.entries {
                if e.userInput == e.documentText { names.insert(e.documentText) }
                else if !e.userInput.isEmpty { cuts[e.userInput] = e.documentText }
            }
            DispatchQueue.main.async {
                self?.lexNames = names.sorted()
                self?.lexShortcuts = cuts
                if self?.mode == 10 { self?.rebuild() }
            }
        }
    }

    func currentWord() -> String {
        let bf = textDocumentProxy.documentContextBeforeInput ?? ""
        var w = ""
        for c in bf.reversed() {
            if c.isWhitespace || (c.isPunctuation && c != "'") || c.isSymbol { break }
            w.insert(c, at: w.startIndex)
        }
        return w
    }

    var learned: [String: Int] { d.dictionary(forKey: "words") as? [String: Int] ?? [:] }

    func learnLastWord() {
        guard learnOn, !isSecure else { return }
        let kt = textDocumentProxy.keyboardType ?? .default
        guard kt != .emailAddress, kt != .URL, kt != .webSearch else { return }
        let w = currentWord()
        guard w.count >= 2, w.count <= 24, !w.contains(where: { $0.isNumber }) else { return }
        var m = learned
        m[w, default: 0] += 1
        if m.count > 3000 {   // نخلي أكثر الكلمات استخدامًا بس
            m = Dictionary(uniqueKeysWithValues: m.sorted { $0.value > $1.value }.prefix(2500).map { ($0.key, $0.value) })
        }
        d.set(m, forKey: "words")
    }

    func updateSuggestions() {
        guard mode == 0, !sugButtons.isEmpty else { return }
        var out: [String] = []
        if sugOn && !isSecure && !symbols {
            let w = currentWord()
            let lw = w.lowercased()
            if w.isEmpty {
                out = arabic ? ["السلام عليكم", "إن شاء الله", "تمام"] : ["I", "Thanks", "OK"]
            } else {
                if let full = lexShortcuts[w] { out.append(full) }
                out.append(w)
                let names = lexNames.filter { $0.lowercased().hasPrefix(lw) && $0.count > w.count }.prefix(2)
                out.append(contentsOf: names)
                let mine = learned.filter { $0.key.lowercased().hasPrefix(lw) && $0.key.count > w.count }.sorted { $0.value > $1.value }.map { $0.key }.prefix(3)
                out.append(contentsOf: mine)
                let lang = arabic ? "ar" : "en_US"
                if UITextChecker.availableLanguages.contains(lang) {
                    let ns = w as NSString
                    let comps = UITextChecker().completions(forPartialWordRange: NSRange(location: 0, length: ns.length), in: w, language: lang) ?? []
                    out.append(contentsOf: comps.prefix(4))
                }
                if !arabic, shift || w.first?.isUppercase == true { out = out.map { $0.prefix(1).uppercased() + $0.dropFirst() } }
            }
        }
        var seen = Set<String>()
        suggestions = out.filter { seen.insert($0).inserted }.prefix(3).map { $0 }
        for (i, b) in sugButtons.enumerated() {
            let t = i < suggestions.count ? suggestions[i] : ""
            UIView.performWithoutAnimation {
                b.setTitle(i == 0 && !currentWord().isEmpty && t == currentWord() ? "«\(t)»" : t, for: .normal)
                b.layoutIfNeeded()
            }
            b.isEnabled = !t.isEmpty
        }
    }

    @objc func sugTap(_ b: UIButton) {
        guard b.tag < suggestions.count else { return }
        tick()
        let s = suggestions[b.tag]
        let w = currentWord()
        for _ in 0..<w.count { textDocumentProxy.deleteBackward() }
        textDocumentProxy.insertText(s + " ")
        if learnOn && !isSecure && !s.contains(" ") && s.count >= 2 {
            var m = learned; m[s, default: 0] += 1; d.set(m, forKey: "words")
        }
        autoShift()
        updateSuggestions()
    }

    func namesPanel(_ body: UIStackView) {
        let w = currentWord().lowercased()
        let list = panel(body, w.isEmpty ? "👥 أسماء جهات الاتصال — اضغط للإدراج" : "👥 الأسماء اللي تبدأ بـ «\(currentWord())»")
        let names = w.isEmpty ? lexNames : lexNames.filter { $0.lowercased().hasPrefix(w) }
        if lexNames.isEmpty {
            hint(list, "ما لقينا أسماء 🤔\nالكيبورد يقرأ أسماء جهات الاتصال من النظام بنفسه (بدون ما تطلع من جوالك). إذا ما طلعت، شغّل «السماح بالوصول الكامل» وافتح الكيبورد من جديد.")
        } else if names.isEmpty {
            hint(list, "ما فيه اسم يبدأ بهالحروف — امسح الحروف عشان تشوف الكل")
        }
        var row: UIStackView?
        for (i, n) in names.prefix(300).enumerated() {
            if i % 2 == 0 { row = hrow(38); list.addArrangedSubview(row!) }
            action(row!, n) { [weak self] in
                guard let self = self else { return }
                let cw = self.currentWord()
                if !cw.isEmpty, n.lowercased().hasPrefix(cw.lowercased()) { for _ in 0..<cw.count { self.textDocumentProxy.deleteBackward() } }
                self.insert(n + " ")
            }
        }
        if names.count % 2 == 1, let r = row { r.addArrangedSubview(UIView()) }
        hint(list, "💡 اكتب أول حروف الاسم وافتح 👥 — أو اكتبها في الحروف وبيطلع الاسم في الاقتراحات فوق")
    }

    // MARK: - ردود سريعة

    func quickPanel(_ body: UIStackView) {
        let acts = hrow()
        body.addArrangedSubview(acts)
        action(acts, "➕ احفظ المكتوب كرد سريع") { [weak self] in guard let self = self, !self.isSecure else { return }; self.pushFront("phrases", self.fieldText(), max: 60); self.rebuild() }
        let list = panel(body, "💬 ردود سريعة — اضغط للإدراج")
        for (i, s) in arr("phrases").enumerated() {
            item(list, "⭐ " + s, tap: { [weak self] in self?.insert(s) }, del: { [weak self] in self?.removeAt("phrases", i); self?.rebuild() })
        }
        for s in quickDefaults { item(list, s, tap: { [weak self] in self?.insert(s) }) }
    }

    // MARK: - الحاسبة

    func calcPanel(_ body: UIStackView) {
        let disp = UILabel()
        disp.textColor = ink
        disp.font = .monospacedDigitSystemFont(ofSize: 20, weight: .semibold)
        disp.textAlignment = .left
        disp.adjustsFontSizeToFitWidth = true
        disp.minimumScaleFactor = 0.5
        disp.heightAnchor.constraint(equalToConstant: 30).isActive = true
        body.addArrangedSubview(disp)
        calcLabel = disp
        let keysH = 236 * kh - 30 - 40
        let rh = keysH / 5
        let grid: [[String]] = [["C", "(", ")", "÷"], ["7", "8", "9", "×"], ["4", "5", "6", "−"], ["1", "2", "3", "+"], ["%", "0", ".", "⌫"]]
        for r in grid {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 5
            row.semanticContentAttribute = .forceLeftToRight
            row.isLayoutMarginsRelativeArrangement = true
            row.layoutMargins = UIEdgeInsets(top: 2, left: 2, bottom: 2, right: 2)
            row.heightAnchor.constraint(equalToConstant: rh).isActive = true
            for k in r {
                let isOp = "÷×−+C()%⌫".contains(k)
                let b = makeButton(k, size: 20 * min(fs, 1.15), bg: isOp ? fnBg : keyBg)
                b.addAction(UIAction { [weak self] _ in self?.tick(); self?.calcKey(k) }, for: .touchUpInside)
                row.addArrangedSubview(b)
            }
            body.addArrangedSubview(row)
        }
        let acts = hrow(36)
        acts.isLayoutMarginsRelativeArrangement = true
        acts.layoutMargins = UIEdgeInsets(top: 3, left: 2, bottom: 0, right: 2)
        body.addArrangedSubview(acts)
        action(acts, "= أدرج الناتج") { [weak self] in
            guard let self = self, let v = Calc.eval(self.calcExpr) else { return }
            self.insert(Calc.fmt(v))
        }
        action(acts, "أدرج العملية") { [weak self] in
            guard let self = self, let v = Calc.eval(self.calcExpr) else { return }
            self.insert(self.calcExpr + " = " + Calc.fmt(v))
        }
        action(acts, "+٥٪ ضريبة") { [weak self] in
            guard let self = self, let v = Calc.eval(self.calcExpr) else { return }
            self.calcExpr = Calc.fmt(v * 1.05); self.showCalc()
        }
        action(acts, "احسب المكتوب") { [weak self] in
            guard let self = self else { return }
            let w = self.lastExpression()
            guard !w.isEmpty, Calc.eval(w) != nil else { self.calcLabel?.text = "اكتب عملية مثل 25×4 أول ✍️"; return }
            self.calcExpr = w; self.showCalc()
        }
        showCalc()
    }

    /// آخر عملية حسابية مكتوبة في الخانة (مثلاً «السعر 12.5*3»)
    func lastExpression() -> String {
        let bf = Calc.normalize(textDocumentProxy.documentContextBeforeInput ?? "")
        var out = ""
        for c in bf.reversed() {
            if "0123456789.+-×÷*/()% −".contains(c) { out.insert(c, at: out.startIndex) } else { break }
        }
        return out.trimmingCharacters(in: .whitespaces)
    }

    func calcKey(_ k: String) {
        switch k {
        case "C": calcExpr = ""
        case "⌫": if !calcExpr.isEmpty { calcExpr.removeLast() }
        default: calcExpr += k
        }
        showCalc()
    }

    func showCalc() {
        if calcExpr.isEmpty { calcLabel?.text = "0"; return }
        if let v = Calc.eval(calcExpr) { calcLabel?.text = calcExpr + "  =  " + Calc.fmt(v) } else { calcLabel?.text = calcExpr }
    }

    // MARK: - Pro

    /// يتأكد من شراء Pro من حساب أبل (يشتري المستخدم من تطبيق الكيبورد السحري)
    func checkPro() {
        Task { [weak self] in
            var found = false
            for await r in Transaction.currentEntitlements {
                if case .verified(let t) = r, t.productID == Self.proID, t.revocationDate == nil { found = true }
            }
            guard let self = self else { return }
            let before = self.pro
            if found { self.d.set(true, forKey: "pro") }
            else if self.hasFullAccess { self.d.set(false, forKey: "pro") }
            if before != self.pro { self.rebuild() }
        }
    }

    func proPanel(_ body: UIStackView) {
        let list = panel(body, "⭐ الكيبورد السحري Pro")
        hint(list, "افتح كل المميزات بشراء مرة وحدة، وتبقى لك للأبد:\n\n🎨 16 خلفية إضافية (العنابي، القهوة، اللبان، الجبل الأخضر، ليلة رمضان…)\n🌐 الترجمة لأكثر من 18 لغة\n✍️ الخطوط المزخرفة\n\nللشراء: افتح تطبيق «الكيبورد السحري» واضغط «اشترِ Pro» ⭐\nوكل المميزات الحالية تظل مجانية 💜")
        if !hasFullAccess { hint(list, "إذا اشتريت Pro وما انفتح هنا، فعّل «السماح بالوصول الكامل» 🔓") }
        let r = hrow()
        list.addArrangedSubview(r)
        action(r, "🔄 اشتريت؟ حدّث") { [weak self] in self?.checkPro() }
    }

    // MARK: - التاريخ

    func datePanel(_ body: UIStackView) {
        let list = panel(body, "📅 اضغط للإدراج")
        let now = Date()
        let arL = Locale(identifier: "ar_OM@numbers=latn")
        let greg = Calendar(identifier: .gregorian)
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        let posix = Locale(identifier: "en_US_POSIX")
        let tomorrow = greg.date(byAdding: .day, value: 1, to: now) ?? now
        func f(_ fmt: String, _ loc: Locale, _ cal: Calendar, _ date: Date) -> String {
            let df = DateFormatter()
            df.locale = loc
            df.calendar = cal
            df.timeZone = TimeZone.current
            df.dateFormat = fmt
            return df.string(from: date)
        }
        let g = f("EEEE d MMMM y", arL, greg, now) + "م"
        let h = f("d MMMM y", arL, hijri, now) + " هـ"
        let items: [String] = [
            g,
            h,
            g + " — " + h,
            f("dd/MM/yyyy", posix, greg, now),
            f("h:mm a", arL, greg, now),
            f("EEEE d MMMM y، h:mm a", arL, greg, now),
            f("EEEE, d MMMM yyyy", Locale(identifier: "en_GB"), greg, now),
            f("h:mm a", Locale(identifier: "en_US"), greg, now),
            "بكرة: " + f("EEEE d MMMM y", arL, greg, tomorrow) + "م",
            f("yyyy-MM-dd", posix, greg, now)]
        for s in items { item(list, s, tap: { [weak self] in self?.insert(s) }) }
        hint(list, "التاريخ الهجري حسب تقويم أم القرى، وممكن يختلف يوم عن التقويم الرسمي في عُمان.")
    }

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
        if let pv = pendingVoice {
            action(acts, "📥 أدرج الترجمة") { [weak self] in
                guard let self = self else { return }
                self.insert(pv); self.pendingVoice = nil
                self.d.set(UIPasteboard.general.changeCount, forKey: "vcc")
                self.rebuild(); self.statusLabel?.text = "انكتبت الترجمة ✅"
            }
        } else {
            action(acts, "🌍 ترجم المكتوب") { [weak self] in self?.doTranslate(target) }
        }
        action(acts, "🎤 ترجمة صوتية") { [weak self] in self?.openVoice(target) }
        let u = action(acts, "↩️ تراجع") { [weak self] in
            guard let self = self, let o = self.undoText else { return }
            self.replaceField(o); self.undoText = nil; self.statusLabel?.text = "رجّعنا النص الأصلي ✅"
        }
        u.alpha = undoText == nil ? 0.5 : 1
        let st = UILabel()
        st.text = !hasFullAccess ? "الترجمة تحتاج «السماح بالوصول الكامل» 🔓"
            : pendingVoice.map { "🎤 «" + String($0.prefix(60)) + "»" } ?? "اكتب واضغط «ترجم»، أو اضغط 🎤 وتكلّم بالعربي"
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

    // MARK: - الترجمة الصوتية
    // أبل ما تسمح للكيبورد يستخدم المايكروفون، فنفتح التطبيق يسمع ويترجم، ويرجع النص للكيبورد عن طريق الحافظة

    func openVoice(_ target: String) {
        guard hasFullAccess else { statusLabel?.text = "فعّل «السماح بالوصول الكامل» أول 🔓"; return }
        guard let url = URL(string: "magickb://voice?to=" + target) else { return }
        if !openURL(url) { statusLabel?.text = "افتح تطبيق «الكيبورد السحري» واضغط 🎤 ترجمة صوتية" }
    }

    /// فتح التطبيق من داخل الكيبورد (عن طريق UIApplication في سلسلة المستجيبين)
    @discardableResult
    func openURL(_ url: URL) -> Bool {
        var r: UIResponder? = self
        while let cur = r {
            if let app = cur as? UIApplication {
                let sel = NSSelectorFromString("openURL:options:completionHandler:")
                if app.responds(to: sel), let imp = app.method(for: sel) {
                    typealias Open = @convention(c) (AnyObject, Selector, NSURL, NSDictionary, (@convention(block) (Bool) -> Void)?) -> Void
                    let f = unsafeBitCast(imp, to: Open.self)
                    f(app, sel, url as NSURL, NSDictionary(), nil)
                    return true
                }
            }
            r = cur.next
        }
        return false
    }

    /// لما نرجع من التطبيق: إذا فيه ترجمة صوتية جديدة في الحافظة نعرضها في لوحة الترجمة
    func pickVoiceResult() {
        guard hasFullAccess, pro else { return }
        let pb = UIPasteboard.general
        guard pb.changeCount != d.integer(forKey: "vcc"), pb.contains(pasteboardTypes: [Self.voiceType]) else { return }
        var t: String?
        if let data = pb.data(forPasteboardType: Self.voiceType) { t = String(data: data, encoding: .utf8) }
        if t == nil { t = pb.string }
        guard let text = t, !text.isEmpty else { return }
        pendingVoice = text
        d.set(pb.changeCount, forKey: "vcc")
        mode = 3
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
        let list = panel(body, "🎨 المظهر والإعدادات")
        let tg = hrow()
        list.addArrangedSubview(tg)
        action(tg, (sugOn ? "✅" : "⬜️") + " الاقتراحات") { [weak self] in guard let self = self else { return }; self.d.set(!self.sugOn, forKey: "suggest"); self.rebuild() }
        action(tg, (learnOn ? "✅" : "⬜️") + " تعلّم كلماتي") { [weak self] in guard let self = self else { return }; self.d.set(!self.learnOn, forKey: "learn"); self.rebuild() }
        action(tg, (hapticOn ? "✅" : "⬜️") + " اهتزاز") { [weak self] in guard let self = self else { return }; self.d.set(!self.hapticOn, forKey: "haptic"); self.rebuild() }
        let tg2 = hrow()
        list.addArrangedSubview(tg2)
        action(tg2, "🧹 امسح الكلمات المتعلَّمة (\(learned.count))") { [weak self] in self?.d.removeObject(forKey: "words"); self?.rebuild() }
        if !hasFullAccess { hint(list, "الاهتزاز يحتاج «السماح بالوصول الكامل» 🔓") }
        sizeRow(list, "🔠 حجم الخط", "fontSize")
        sizeRow(list, "📏 حجم الكيبورد", "kbHeight")
        hint(list, "الخلفيات")
        var row: UIStackView?
        for (i, t) in Self.themes.enumerated() {
            if i % 3 == 0 { row = hrow(48); list.addArrangedSubview(row!) }
            let b = GradientButton(c1: UIColor(hex: t.0), c2: UIColor(hex: t.1))
            let lk = !pro && i >= Self.freeThemes
            b.setTitle((i == theme ? "✓ " : "") + (lk ? "🔒 " : "") + t.3, for: .normal)
            if lk { b.alpha = 0.6 }
            b.setTitleColor(t.2 ? UIColor(white: 0.13, alpha: 1) : .white, for: .normal)
            b.titleLabel?.font = .boldSystemFont(ofSize: 14)
            b.layer.cornerRadius = 12
            b.clipsToBounds = true
            if i == theme { b.layer.borderWidth = 3; b.layer.borderColor = UIColor.white.cgColor }
            b.addAction(UIAction { [weak self] _ in
                guard let self = self else { return }
                if lk { self.mode = 98 } else { self.d.set(i, forKey: "theme") }
                self.rebuild()
            }, for: .touchUpInside)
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

/// عشان صوت النقر يشتغل (حسب إعداد «نقرات لوحة المفاتيح» في الآيفون)
final class KBInputView: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

/// صف حروف: اللمسة بين زرّين تروح لأقرب زر (كتابة أسلس وأخطاء أقل)
final class KeyRow: UIStackView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let v = super.hitTest(point, with: event)
        if v != nil && v !== self { return v }
        guard self.point(inside: point, with: event) else { return v }
        var best: UIView?
        var bd = CGFloat.greatestFiniteMagnitude
        for s in arrangedSubviews where !s.isHidden {
            let dx = abs(s.frame.midX - point.x)
            if dx < bd { bd = dx; best = s }
        }
        return best ?? v
    }
}

/// حاسبة بسيطة: + − × ÷ ( ) % والأرقام العربية
enum Calc {
    static func normalize(_ s: String) -> String {
        var o = ""
        for c in s {
            if let v = c.unicodeScalars.first?.value, c.unicodeScalars.count == 1 {
                if v >= 0x0660 && v <= 0x0669 { o.append(Character(Unicode.Scalar(v - 0x0660 + 48)!)); continue }
                if v >= 0x06F0 && v <= 0x06F9 { o.append(Character(Unicode.Scalar(v - 0x06F0 + 48)!)); continue }
            }
            if c == "٫" { o.append("."); continue }
            o.append(c)
        }
        return o
    }

    static func eval(_ input: String) -> Double? {
        let s = Array(normalize(input).replacingOccurrences(of: " ", with: ""))
        guard !s.isEmpty else { return nil }
        var i = 0
        func peek() -> Character? { i < s.count ? s[i] : nil }
        func isAdd(_ c: Character) -> Bool { c == "+" }
        func isSub(_ c: Character) -> Bool { c == "-" || c == "−" }
        func isMul(_ c: Character) -> Bool { c == "×" || c == "*" || c == "x" }
        func isDiv(_ c: Character) -> Bool { c == "÷" || c == "/" }
        func number() -> Double? {
            var t = ""
            while let c = peek(), c.isASCII, c.isNumber || c == "." { t.append(c); i += 1 }
            return Double(t)
        }
        func factor() -> Double? {
            guard let c = peek() else { return nil }
            var v: Double?
            if isSub(c) { i += 1; return factor().map { -$0 } }
            if c == "+" { i += 1; return factor() }
            if c == "(" {
                i += 1
                v = expr()
                if peek() == ")" { i += 1 }
            } else { v = number() }
            while let p = peek(), p == "%", let x = v { i += 1; v = x / 100 }
            return v
        }
        func term() -> Double? {
            guard var v = factor() else { return nil }
            while let c = peek(), isMul(c) || isDiv(c) {
                i += 1
                guard let r = factor() else { return nil }
                if isMul(c) { v *= r } else { if r == 0 { return nil }; v /= r }
            }
            return v
        }
        func expr() -> Double? {
            guard var v = term() else { return nil }
            while let c = peek(), isAdd(c) || isSub(c) {
                i += 1
                guard let r = term() else { return nil }
                v = isAdd(c) ? v + r : v - r
            }
            return v
        }
        let v = expr()
        return i == s.count ? v : nil
    }

    static func fmt(_ v: Double) -> String {
        if v.isNaN || v.isInfinite { return "—" }
        if abs(v - v.rounded()) < 1e-9 && abs(v) < 1e15 { return String(Int64(v.rounded())) }
        var t = String(format: "%.6f", v)
        while t.hasSuffix("0") { t.removeLast() }
        if t.hasSuffix(".") { t.removeLast() }
        return t
    }
}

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
