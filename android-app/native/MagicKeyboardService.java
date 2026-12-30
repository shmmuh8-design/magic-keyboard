package com.techlights.magickeyboard;

import android.Manifest;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.database.Cursor;
import android.graphics.drawable.InsetDrawable;
import android.icu.text.SimpleDateFormat;
import android.icu.util.ULocale;
import android.provider.ContactsContract;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.inputmethodservice.InputMethodService;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import android.os.Bundle;
import android.speech.RecognitionListener;
import android.speech.RecognizerIntent;
import android.speech.SpeechRecognizer;
import android.speech.tts.TextToSpeech;
import java.util.Locale;
import android.text.InputType;
import android.text.TextUtils;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.HapticFeedbackConstants;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.ExtractedText;
import android.view.inputmethod.ExtractedTextRequest;
import android.view.inputmethod.InputConnection;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.Iterator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.TreeSet;

/**
 * الكيبورد السحري — لوحة مفاتيح عربي/إنجليزي مع:
 * اقتراحات وأسماء، حافظة، مفكرة، ردود سريعة، حاسبة، تاريخ، ترجمة، روابط التواصل، خطوط، خلفيات، وإيموجي.
 * لا يرسل أي شي يكتبه المستخدم — الترجمة فقط لما يضغط زر الترجمة بنفسه.
 * الكلمات المتعلَّمة للاقتراحات محفوظة في الجوال بس، وتنطفي من المظهر.
 */
public class MagicKeyboardService extends InputMethodService {

    static final String PREFS = "magic_kb";

    // الخلفيات — نفس الترتيب في التطبيق (index.html)
    static final int[][] THEMES = {
            {0xFF6A11CB, 0xFF2575FC, 0}, {0xFFFF512F, 0xFFDD2476, 0}, {0xFF00C6FF, 0xFF0072FF, 0},
            {0xFF11998E, 0xFF38EF7D, 0}, {0xFFF7971E, 0xFFFFD200, 1}, {0xFF0F2027, 0xFF2C5364, 0},
            {0xFFEE9CA7, 0xFFFFDDE1, 1}, {0xFF41295A, 0xFF2F0743, 0}, {0xFFFF9966, 0xFFFF5E62, 0},
            {0xFF134E5E, 0xFF71B280, 0}, {0xFFC471F5, 0xFFFA71CD, 0}, {0xFF232526, 0xFF414345, 0},
            {0xFF5C0F1E, 0xFF9B1B30, 0}, {0xFF3B0D18, 0xFF7A2C3E, 0}, {0xFF3E2723, 0xFF8D6E63, 0}, {0xFFF5E6CA, 0xFFE8D3A8, 1}, {0xFFC9A26B, 0xFFEED9B1, 1}, {0xFF0B3D2E, 0xFF2E7D32, 0}, {0xFF00838F, 0xFF4DD0E1, 0}, {0xFF0F1C3F, 0xFF1E3A8A, 0}, {0xFFFF6F61, 0xFFFFA07A, 0}, {0xFFBDC3C7, 0xFFECF0F1, 1}, {0xFFECECEF, 0xFFD3D4D9, 1}, {0xFF1A1A40, 0xFF4B3B8F, 0}
    };
    static final int FREE_THEMES = 8;   // أول 8 خلفيات مجانية، والباقي Pro
    static final String[] THEME_NAMES = {"بنفسجي سحري", "غروب", "بحر", "نعناع", "ذهبي", "ليل",
            "وردي", "فضاء", "خوخي", "زمرد", "لافندر", "أسود",
            "عنابي", "عنابي ملكي", "قهوة", "لبان", "رمل", "الجبل الأخضر", "فيروزي", "كحلي", "مرجاني", "فضي", "أبيض", "ليلة رمضان"};

    static final String[][] AR = {
            {"ض", "ص", "ث", "ق", "ف", "غ", "ع", "ه", "خ", "ح", "ج"},
            {"ش", "س", "ي", "ب", "ل", "ا", "ت", "ن", "م", "ك", "ط"},
            {"ئ", "ء", "ؤ", "ر", "لا", "ى", "ة", "و", "ز", "ظ", "⌫"}};
    static final String[][] AR2 = {{"ذ", "د", "أ", "إ", "آ", "ـ"}};
    static final String[][] EN = {
            {"q", "w", "e", "r", "t", "y", "u", "i", "o", "p"},
            {"a", "s", "d", "f", "g", "h", "j", "k", "l"},
            {"⇧", "z", "x", "c", "v", "b", "n", "m", "⌫"}};
    static final String[][] SYM = {
            {"1", "2", "3", "4", "5", "6", "7", "8", "9", "0"},
            {"@", "#", "$", "%", "&", "-", "+", "(", ")", "/"},
            {"*", "\"", "'", ":", "؛", "!", "؟", "?", "_", "⌫"}};
    static final String EMOJI = "😀 😂 🤣 😊 😍 🥰 😘 😎 🤩 🥳 😇 🙂 😉 🤔 😅 😢 😭 😡 😴 🤗 🙏 👍 👌 👏 💪 🤝 ✌️ 👋 ❤️ 💙 💚 💛 🧡 💜 🤍 💔 🔥 ✨ 🌙 ⭐ 🌹 🌸 🌴 ☕ 🍰 🎉 🎁 🕌 📿 🤲 ✅ ❌ 💯 📍 📞 💬 🚗 🏠 💧 ☀️";

    static final String[][] LANGS = {{"en", "English"}, {"ar", "العربية"}, {"fr", "Français"}, {"es", "Español"},
            {"de", "Deutsch"}, {"tr", "Türkçe"}, {"ur", "اردو"}, {"hi", "हिन्दी"}, {"fa", "فارسی"},
            {"ru", "Русский"}, {"zh-CN", "中文"}, {"it", "Italiano"}, {"pt", "Português"}, {"id", "Indonesia"},
            {"bn", "বাংলা"}, {"sw", "Kiswahili"}, {"ja", "日本語"}, {"ko", "한국어"}};

    // [المفتاح, الأيقونة, الاسم, بداية الرابط]
    static final String[][] SOCIAL = {
            {"wa", "🟢", "واتساب", "https://wa.me/"}, {"ig", "📸", "إنستغرام", "https://instagram.com/"},
            {"x", "✖️", "إكس", "https://x.com/"}, {"tt", "🎵", "تيك توك", "https://www.tiktok.com/@"},
            {"sc", "👻", "سناب", "https://snapchat.com/add/"}, {"fb", "📘", "فيسبوك", "https://facebook.com/"},
            {"yt", "▶️", "يوتيوب", "https://youtube.com/@"}, {"web", "🌐", "موقعي", ""}};

    static final String[] QUICK = {"السلام عليكم ورحمة الله وبركاته", "وعليكم السلام ورحمة الله وبركاته", "إن شاء الله", "ما شاء الله تبارك الله",
            "جزاك الله خير", "مشكور ما قصرت 🌹", "تمام ✅", "في الطريق 🚗", "بتصل فيك بعد شوي 📞", "الحين مشغول، بكلمك بعدين",
            "مبروك 🎉", "الله يعافيك", "صباح الخير ☀️", "مساء الخير 🌙", "تصبح على خير 🌙", "وين موقعك؟ 📍"};
    // [أيقونة، اسم، رقم الوضع]
    static final String[][] TOOLS = {{"⌨️", "الحروف", "0"}, {"📋", "الحافظة", "1"}, {"📝", "المفكرة", "2"}, {"💬", "ردود سريعة", "11"},
            {"👥", "الأسماء", "10"}, {"🧮", "الحاسبة", "8"}, {"📅", "التاريخ", "9"}, {"🌐", "الترجمة", "3"},
            {"🔗", "حساباتي", "4"}, {"😊", "إيموجي", "6"}, {"✍️", "الخطوط", "7"}, {"🎨", "المظهر", "5"}};
    // كلمات شائعة للاقتراحات قبل ما يتعلّم كلماتك
    static final String[] COMMON = ("السلام عليكم الله إن شاء ما شاء الحمد لله مرحبا هلا أهلا وسهلا شكرا مشكور تمام زين طيب الحين بعدين بكرة اليوم أمس "
            + "وين متى كيف ليش شو منو أنا أنت إنت نحن هو هي هم عندي عندك أبغى أبي تبي نبي يبغى أريد ممكن لازم يمكن خلاص يالله صباح مساء الخير "
            + "النور سلامات حبيبي أخوي أختي الوالد الوالدة البيت الشغل الدوام المسجد السوق السيارة الطريق موعد اتصل اتصال رسالة واتساب الموقع "
            + "مسقط عمان صلالة صحار نزوى السيب مطرح بوشر العامرات قريات بركاء الرستاق صور إبراء عبري ريال بيسة الفلوس السعر كم الطلب التوصيل "
            + "المحل الزبون الفاتورة جديد قديم كبير صغير كثير شوي واجد أكيد صح غلط مبروك عساك بخير الله يعافيك جزاك يسلمو تصبح على").split(" ");
    static final String[] COMMON_EN = ("the and you that have for not with this but from they say her she will one all would there their what "
            + "about which when make can like time just know take people into year your good some could them see other than then now "
            + "look only come over think also back after use work first well way even new want because any these give day most thanks "
            + "please hello okay sorry tomorrow today tonight meeting morning evening weekend price order delivery location address").split(" ");

    SharedPreferences sp;
    final Handler h = new Handler(Looper.getMainLooper());
    LinearLayout root, body;
    FrameLayout frame;
    TextView preview, shiftKey, calcLabel;
    final List<TextView> charKeys = new ArrayList<>();
    final TextView[] sugViews = new TextView[3];
    final List<String> sugs = new ArrayList<>();
    final List<String> names = new ArrayList<>();
    boolean autoShifted = false, namesLoading = false;
    long lastSpace = 0;
    int delTicks = 0;
    String calcExpr = "";
    TextView status;
    SpeechRecognizer sr;
    TextToSpeech tts;
    boolean listening = false;
    String lastVoice, lastVoiceLang;
    int mode = 0; // 0 حروف، 1 حافظة، 2 مفكرة، 3 ترجمة، 4 تواصل، 5 مظهر، 6 إيموجي، 7 خطوط، 8 حاسبة، 9 تاريخ، 10 أسماء، 11 ردود، 99 الأدوات
    boolean arabic = true, symbols = false, shift = false, dark = false;
    String undoText = null;
    ClipboardManager cm;
    ClipboardManager.OnPrimaryClipChangedListener clipListener;

    static final float[] SCALES = {0.85f, 1f, 1.15f, 1.3f};
    static final String[] SCALE_NAMES = {"صغير", "وسط", "كبير", "كبير جدًا"};
    float fs() { return SCALES[Math.max(0, Math.min(3, sp.getInt("fontSize", 1)))]; }
    boolean pro() { return sp.getBoolean("pro", false); }
    boolean locked(int m) { return !pro() && (m == 3 || m == 7); }
    boolean learnOn() { return sp.getBoolean("learn", true); }
    boolean sugOn() { return sp.getBoolean("suggest", true); }
    boolean hapticOn() { return sp.getBoolean("haptic", true); }
    float kh() { return SCALES[Math.max(0, Math.min(3, sp.getInt("kbHeight", 1)))]; }

    int dp(float v) { return (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, getResources().getDisplayMetrics()); }

    @Override
    public void onCreate() {
        super.onCreate();
        sp = getSharedPreferences(PREFS, MODE_PRIVATE);
        arabic = sp.getBoolean("arabic", true);
        cm = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
        clipListener = new ClipboardManager.OnPrimaryClipChangedListener() {
            @Override public void onPrimaryClipChanged() { saveClipFromSystem(); }
        };
        try { cm.addPrimaryClipChangedListener(clipListener); } catch (Exception ignored) { }
    }

    @Override
    public void onDestroy() {
        try { cm.removePrimaryClipChangedListener(clipListener); } catch (Exception ignored) { }
        try { if (sr != null) sr.destroy(); } catch (Exception ignored) { }
        try { if (tts != null) tts.shutdown(); } catch (Exception ignored) { }
        super.onDestroy();
    }

    @Override
    public void onFinishInputView(boolean finishing) {
        super.onFinishInputView(finishing);
        if (listening) { try { sr.cancel(); } catch (Exception ignored) { } listening = false; }
    }

    @Override
    public View onCreateInputView() {
        frame = new FrameLayout(this);
        root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        frame.addView(root, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        preview = new TextView(this);
        preview.setGravity(Gravity.CENTER);
        preview.setTextColor(0xFF1A1A1A);
        preview.setBackground(pill(0xF7FFFFFF, 10));
        preview.setElevation(dp(4));
        preview.setVisibility(View.GONE);
        frame.addView(preview, new FrameLayout.LayoutParams(dp(46), dp(60)));
        rebuild();
        return frame;
    }

    @Override
    public void onStartInputView(EditorInfo info, boolean restarting) {
        super.onStartInputView(info, restarting);
        mode = 0; symbols = false; shift = false; undoText = null;
        int cls = info.inputType & InputType.TYPE_MASK_CLASS;
        if (cls == InputType.TYPE_CLASS_NUMBER || cls == InputType.TYPE_CLASS_PHONE) symbols = true;
        if (root != null) { rebuild(); autoShift(); updateSugs(); }
        loadNames();
    }

    @Override
    public void onUpdateSelection(int oldSelStart, int oldSelEnd, int newSelStart, int newSelEnd, int candStart, int candEnd) {
        super.onUpdateSelection(oldSelStart, oldSelEnd, newSelStart, newSelEnd, candStart, candEnd);
        if (mode == 0 && root != null) { autoShift(); updateSugs(); }
    }

    boolean isPassword() {
        EditorInfo ei = getCurrentInputEditorInfo();
        if (ei == null) return false;
        int v = ei.inputType & InputType.TYPE_MASK_VARIATION;
        return v == InputType.TYPE_TEXT_VARIATION_PASSWORD || v == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD
                || v == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD || v == InputType.TYPE_NUMBER_VARIATION_PASSWORD;
    }

    // ---------------- البناء ----------------
    void rebuild() {
        root.removeAllViews();
        int t = Math.max(0, Math.min(THEMES.length - 1, sp.getInt("theme", 0)));
        if (!pro() && t >= FREE_THEMES) t = 0;
        if (locked(mode)) mode = 98;
        dark = THEMES[t][2] == 1;
        GradientDrawable bg = new GradientDrawable(GradientDrawable.Orientation.TL_BR, new int[]{THEMES[t][0], THEMES[t][1]});
        root.setBackground(bg);
        root.setPadding(dp(3), dp(4), dp(3), dp(6));
        if (preview != null) preview.setVisibility(View.GONE);
        charKeys.clear(); shiftKey = null;
        for (int i = 0; i < 3; i++) sugViews[i] = null;
        root.addView(topBar());
        body = new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL);
        root.addView(body, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(232 * kh())));
        if (mode == 0) keys();
        else if (mode == 1) clipsPanel();
        else if (mode == 2) notesPanel();
        else if (mode == 3) translatePanel();
        else if (mode == 4) socialPanel();
        else if (mode == 5) themesPanel();
        else if (mode == 6) emojiPanel();
        else if (mode == 7) fontsPanel();
        else if (mode == 8) calcPanel();
        else if (mode == 9) datePanel();
        else if (mode == 10) namesPanel();
        else if (mode == 11) quickPanel();
        else if (mode == 99) toolsMenu();
        else if (mode == 98) proPanel();
        if (mode == 0) updateSugs();
    }

    int txt() { return dark ? 0xFF222222 : Color.WHITE; }

    GradientDrawable pill(int color, float r) {
        GradientDrawable d = new GradientDrawable();
        d.setColor(color);
        d.setCornerRadius(dp(r));
        return d;
    }

    TextView btn(String label, float size, int bgColor) {
        TextView v = new TextView(this);
        v.setText(label);
        v.setTextSize(TypedValue.COMPLEX_UNIT_SP, size);
        v.setTextColor(txt());
        v.setGravity(Gravity.CENTER);
        v.setSingleLine(true);
        v.setBackground(pill(bgColor, 9));
        return v;
    }

    /** الشريط العلوي: في الحروف = ✨ + الاقتراحات، وفي اللوحات = ✨ + رجوع للحروف + العنوان */
    View topBar() {
        LinearLayout bar = new LinearLayout(this);
        bar.setOrientation(LinearLayout.HORIZONTAL);
        bar.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        bar.setGravity(Gravity.CENTER_VERTICAL);
        TextView menu = btn("✨", 19, mode == 99 ? (dark ? 0x55000000 : 0x55FFFFFF) : 0x00000000);
        menu.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) { tap(v); mode = mode == 99 ? 0 : 99; rebuild(); }
        });
        LinearLayout.LayoutParams ml = new LinearLayout.LayoutParams(dp(46), dp(40));
        ml.setMargins(dp(2), 0, dp(2), dp(4));
        bar.addView(menu, ml);
        if (mode == 0) {
            LinearLayout sv = new LinearLayout(this);
            sv.setOrientation(LinearLayout.HORIZONTAL);
            sv.setLayoutDirection(arabic ? View.LAYOUT_DIRECTION_RTL : View.LAYOUT_DIRECTION_LTR);
            for (int i = 0; i < 3; i++) {
                final int idx = i;
                TextView b = btn("", 16 * fs(), 0x00000000);
                b.setEllipsize(TextUtils.TruncateAt.END);
                b.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View v) { sugTap(v, idx); } });
                sv.addView(b, new LinearLayout.LayoutParams(0, dp(40), 1));
                sugViews[i] = b;
            }
            LinearLayout.LayoutParams sl = new LinearLayout.LayoutParams(0, dp(40), 1);
            sl.setMargins(0, 0, 0, dp(4));
            bar.addView(sv, sl);
        } else {
            TextView back = btn("⌨️", 18, 0x00000000);
            back.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View v) { tap(v); mode = 0; rebuild(); } });
            LinearLayout.LayoutParams bl = new LinearLayout.LayoutParams(dp(46), dp(40));
            bl.setMargins(dp(2), 0, dp(2), dp(4));
            bar.addView(back, bl);
            String title = mode == 98 ? "⭐ Pro" : "✨ الأدوات";
            for (String[] t : TOOLS) if (Integer.parseInt(t[2]) == mode) title = t[0] + " " + t[1];
            TextView tl = new TextView(this);
            tl.setText(title);
            tl.setTextColor(txt());
            tl.setTypeface(Typeface.DEFAULT_BOLD);
            tl.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
            tl.setGravity(Gravity.RIGHT | Gravity.CENTER_VERTICAL);
            tl.setPadding(dp(6), 0, dp(6), 0);
            bar.addView(tl, new LinearLayout.LayoutParams(0, dp(40), 1));
        }
        return bar;
    }

    void toolsMenu() {
        int rowH = (int) ((232 * kh()) / 3);
        for (int r = 0; r < 3; r++) {
            LinearLayout row = hrow();
            body.addView(row, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(rowH)));
            for (int c = 0; c < 4; c++) {
                final String[] t = TOOLS[r * 4 + c];
                final boolean lk = locked(Integer.parseInt(t[2]));
                TextView b = btn((lk ? "🔒" : t[0]) + "\n" + t[1], 13 * Math.min(fs(), 1.15f), dark ? 0x66FFFFFF : 0x2EFFFFFF);
                b.setSingleLine(false);
                b.setMaxLines(2);
                b.setTypeface(Typeface.DEFAULT_BOLD);
                b.setBackground(pill(dark ? 0x66FFFFFF : 0x2EFFFFFF, 14));
                b.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View v) { tap(v); mode = lk ? 98 : Integer.parseInt(t[2]); rebuild(); } });
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1);
                lp.setMargins(dp(4), dp(4), dp(4), dp(4));
                row.addView(b, lp);
            }
        }
    }

    void tap(View v) { if (!hapticOn()) return; try { v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP); } catch (Exception ignored) { } }

    // ---------------- الحروف ----------------
    void keys() {
        String[][] rows = symbols ? SYM : (arabic ? AR : EN);
        int keyBg = dark ? 0x66FFFFFF : 0x33FFFFFF;
        if (arabic && !symbols) {
            // صف إضافي صغير للهمزات
            body.addView(keyRow(AR2[0], keyBg, 34));
        }
        for (String[] r : rows) body.addView(keyRow(r, keyBg, arabic && !symbols ? 46 : 50));
        // الصف الأخير
        LinearLayout last = new LinearLayout(this);
        last.setOrientation(LinearLayout.HORIZONTAL);
        int fn = dark ? 0x44000000 : 0x26000000;
        addKey(last, symbols ? (arabic ? "أب" : "ABC") : "123", 1.4f, fn, 50, "SYM");
        addKey(last, "🌐", 1.1f, fn, 50, "LANG");
        addKey(last, arabic ? "،" : ",", 1f, keyBg, 50, null);
        addKey(last, arabic ? "مسافة" : "space", 4f, keyBg, 50, "SPACE");
        addKey(last, ".", 1f, keyBg, 50, null);
        addKey(last, "⏎", 1.5f, fn, 50, "ENTER");
        body.addView(last);
    }

    LinearLayout keyRow(String[] r, int keyBg, int hh) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER);
        if (arabic && !symbols) row.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        for (String k : r) {
            if (k.equals("⌫")) addKey(row, k, 1.3f, dark ? 0x44000000 : 0x26000000, hh, "DEL");
            else if (k.equals("⇧")) shiftKey = addKey(row, shift ? "⬆" : k, 1.3f, shift ? 0x88FFFFFF : (dark ? 0x44000000 : 0x26000000), hh, "SHIFT");
            else addKey(row, (shift && !arabic && !symbols) ? k.toUpperCase() : k, 1f, keyBg, hh, null);
        }
        return row;
    }

    TextView addKey(LinearLayout row, final String label, float weight, int color, int hh, final String action) {
        final TextView k = btn(label, (action == null ? 21 : (label.length() > 3 ? 14 : 18)) * fs(), color);
        if (action == null) k.setTypeface(Typeface.DEFAULT);
        // الخلفية داخل الخانة، والمسافة بين الأزرار تحسب على أقرب زر (لمسة أسهل وأخطاء أقل)
        k.setBackground(new InsetDrawable(pill(color, 9), dp(2), dp(3), dp(2), dp(3)));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(hh * kh()), weight);
        row.addView(k, lp);
        if ("DEL".equals(action)) {
            final Runnable rep = new Runnable() {
                @Override public void run() {
                    delTicks++;
                    if (delTicks > 14) deleteWord(); else del();
                    h_post(this, 70);
                }
            };
            k.setOnTouchListener(new View.OnTouchListener() {
                @Override public boolean onTouch(View v, MotionEvent e) {
                    if (e.getAction() == MotionEvent.ACTION_DOWN) { tap(v); delTicks = 0; del(); h.postDelayed(rep, 400); v.setAlpha(.6f); }
                    else if (e.getAction() == MotionEvent.ACTION_UP || e.getAction() == MotionEvent.ACTION_CANCEL) { h.removeCallbacks(rep); v.setAlpha(1f); }
                    return true;
                }
            });
            return k;
        }
        if ("SPACE".equals(action)) {
            // اضغط = مسافة، اسحب يمين/يسار = حرّك المؤشر
            k.setOnTouchListener(new View.OnTouchListener() {
                float x0, done; boolean moved;
                @Override public boolean onTouch(View v, MotionEvent e) {
                    switch (e.getActionMasked()) {
                        case MotionEvent.ACTION_DOWN: x0 = e.getRawX(); done = 0; moved = false; tap(v); v.setAlpha(.7f); return true;
                        case MotionEvent.ACTION_MOVE: {
                            float dx = e.getRawX() - x0 - done;
                            float step = dp(11);
                            if (Math.abs(e.getRawX() - x0) > dp(12)) moved = true;
                            if (moved && Math.abs(dx) >= step) {
                                int n = (int) (dx / step);
                                moveCursor(arabic ? -n : n);
                                done += n * step;
                            }
                            return true;
                        }
                        case MotionEvent.ACTION_UP: v.setAlpha(1f); if (!moved) spaceKey(); else updateSugs(); return true;
                        case MotionEvent.ACTION_CANCEL: v.setAlpha(1f); return true;
                    }
                    return true;
                }
            });
            return k;
        }
        if (action == null) {
            charKeys.add(k);
            k.setOnTouchListener(new View.OnTouchListener() {
                @Override public boolean onTouch(View v, MotionEvent e) {
                    int a = e.getActionMasked();
                    if (a == MotionEvent.ACTION_DOWN) showPreview(k);
                    else if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_CANCEL) preview.setVisibility(View.GONE);
                    return false;
                }
            });
        }
        k.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) {
                tap(v);
                InputConnection ic = getCurrentInputConnection();
                if (action == null) {
                    String t = k.getText().toString();
                    if (ic != null) {
                        if (".,،؟?!؛:".contains(t)) learnLastWord();
                        CharSequence bf = ic.getTextBeforeCursor(2, 0);
                        if (".,،؟?!".contains(t) && bf != null && bf.length() == 2 && bf.charAt(1) == ' ' && bf.charAt(0) != ' ') {
                            ic.deleteSurroundingText(1, 0); ic.commitText(t + " ", 1);   // نلزق النقطة بالكلمة
                        } else ic.commitText(t, 1);
                    }
                    if (shift) { shift = false; autoShifted = false; refreshCase(); }
                    return;
                }
                switch (action) {
                    case "ENTER": learnLastWord(); enter(); break;
                    case "SYM": symbols = !symbols; rebuild(); break;
                    case "LANG": arabic = !arabic; symbols = false; shift = false; sp.edit().putBoolean("arabic", arabic).apply(); rebuild(); autoShift(); break;
                    case "SHIFT": shift = !shift; autoShifted = false; refreshCase(); break;
                }
            }
        });
        return k;
    }

    void showPreview(TextView k) {
        if (preview == null || frame == null || k.getWidth() == 0) return;
        int[] a = new int[2], f = new int[2];
        k.getLocationInWindow(a);
        frame.getLocationInWindow(f);
        int w = Math.max(k.getWidth() + dp(14), dp(46)), hh = k.getHeight() + dp(10);
        preview.setText(k.getText());
        preview.setTextSize(TypedValue.COMPLEX_UNIT_SP, 28 * fs());
        FrameLayout.LayoutParams lp = (FrameLayout.LayoutParams) preview.getLayoutParams();
        lp.width = w; lp.height = hh;
        preview.setLayoutParams(lp);
        float x = a[0] - f[0] + k.getWidth() / 2f - w / 2f;
        x = Math.max(dp(2), Math.min(x, frame.getWidth() - w - dp(2)));
        preview.setX(x);
        preview.setY(Math.max(0, a[1] - f[1] - hh + dp(6)));
        preview.setVisibility(View.VISIBLE);
        preview.bringToFront();
    }

    void refreshCase() {
        if (arabic || symbols) return;
        for (TextView k : charKeys) {
            String t = k.getText().toString();
            k.setText(shift ? t.toUpperCase() : t.toLowerCase());
        }
        if (shiftKey != null) {
            shiftKey.setText(shift ? "⬆" : "⇧");
            int c = shift ? 0x88FFFFFF : (dark ? 0x44000000 : 0x26000000);
            shiftKey.setBackground(new InsetDrawable(pill(c, 9), dp(2), dp(3), dp(2), dp(3)));
        }
    }

    /** حرف كبير تلقائي في بداية الجملة (إنجليزي) — حسب إعداد الخانة */
    void autoShift() {
        if (mode != 0 || arabic || symbols) return;
        InputConnection ic = getCurrentInputConnection();
        EditorInfo ei = getCurrentInputEditorInfo();
        if (ic == null || ei == null) return;
        boolean want = ic.getCursorCapsMode(ei.inputType) != 0;
        if (want && !shift) { shift = true; autoShifted = true; refreshCase(); }
        else if (!want && shift && autoShifted) { shift = false; autoShifted = false; refreshCase(); }
    }

    void spaceKey() {
        InputConnection ic = getCurrentInputConnection();
        if (ic == null) return;
        long now = System.currentTimeMillis();
        CharSequence bf = ic.getTextBeforeCursor(2, 0);
        // مسافتين ورا بعض = نقطة
        if (now - lastSpace < 900 && bf != null && bf.length() == 2 && bf.charAt(1) == ' ' && Character.isLetterOrDigit(bf.charAt(0))) {
            ic.deleteSurroundingText(1, 0);
            ic.commitText(". ", 1);
            lastSpace = 0;
            return;
        }
        learnLastWord();
        ic.commitText(" ", 1);
        lastSpace = now;
    }

    void moveCursor(int n) {
        InputConnection ic = getCurrentInputConnection();
        if (ic == null || n == 0) return;
        ExtractedText et = ic.getExtractedText(new ExtractedTextRequest(), 0);
        if (et == null || et.text == null) {
            int code = n > 0 ? KeyEvent.KEYCODE_DPAD_RIGHT : KeyEvent.KEYCODE_DPAD_LEFT;
            for (int i = 0; i < Math.abs(n); i++) sendDownUpKeyEvents(code);
            return;
        }
        int pos = et.startOffset + et.selectionEnd + n;
        pos = Math.max(et.startOffset, Math.min(pos, et.startOffset + et.text.length()));
        ic.setSelection(pos, pos);
    }

    void deleteWord() {
        InputConnection ic = getCurrentInputConnection();
        if (ic == null) return;
        CharSequence bf = ic.getTextBeforeCursor(60, 0);
        if (bf == null || bf.length() == 0) return;
        int n = 0;
        boolean seen = false;
        for (int i = bf.length() - 1; i >= 0; i--) {
            char c = bf.charAt(i);
            boolean sep = Character.isWhitespace(c) || ".,،؟?!؛:".indexOf(c) >= 0;
            if (sep && seen) break;
            if (!sep) seen = true;
            n++;
        }
        ic.deleteSurroundingText(Math.max(n, 1), 0);
    }

    // ---------------- الاقتراحات والأسماء ----------------
    String currentWord() {
        InputConnection ic = getCurrentInputConnection();
        if (ic == null) return "";
        CharSequence bf = ic.getTextBeforeCursor(48, 0);
        if (bf == null) return "";
        int i = bf.length();
        while (i > 0) {
            char c = bf.charAt(i - 1);
            if (Character.isWhitespace(c) || (".,،؟?!؛:\"()[]{}@#/\\".indexOf(c) >= 0)) break;
            i--;
        }
        return bf.subSequence(i, bf.length()).toString();
    }

    JSONObject learned() {
        try { return new JSONObject(sp.getString("words", "{}")); } catch (Exception e) { return new JSONObject(); }
    }

    boolean noLearnField() {
        EditorInfo ei = getCurrentInputEditorInfo();
        if (ei == null) return true;
        int v = ei.inputType & InputType.TYPE_MASK_VARIATION;
        return isPassword() || v == InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS || v == InputType.TYPE_TEXT_VARIATION_URI
                || v == InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS || (ei.inputType & InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS) != 0;
    }

    void learnWord(String w) {
        if (!learnOn() || noLearnField() || w == null) return;
        if (w.length() < 2 || w.length() > 24 || w.matches(".*[0-9٠-٩].*")) return;
        try {
            JSONObject m = learned();
            m.put(w, m.optInt(w, 0) + 1);
            if (m.length() > 3000) {   // نخلي أكثر الكلمات استخدامًا
                List<String> keys = new ArrayList<>();
                Iterator<String> it = m.keys();
                while (it.hasNext()) keys.add(it.next());
                final JSONObject mm = m;
                Collections.sort(keys, (x, y) -> mm.optInt(y) - mm.optInt(x));
                JSONObject n = new JSONObject();
                for (int i = 0; i < 2500; i++) n.put(keys.get(i), m.optInt(keys.get(i)));
                m = n;
            }
            sp.edit().putString("words", m.toString()).apply();
        } catch (Exception ignored) { }
    }

    void learnLastWord() { learnWord(currentWord()); }

    boolean hasContacts() { return checkSelfPermission(Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED; }

    void loadNames() {
        if (namesLoading || !hasContacts()) return;
        namesLoading = true;
        new Thread(new Runnable() {
            @Override public void run() {
                TreeSet<String> set = new TreeSet<>();
                try (Cursor c = getContentResolver().query(ContactsContract.Contacts.CONTENT_URI,
                        new String[]{ContactsContract.Contacts.DISPLAY_NAME_PRIMARY}, null, null, null)) {
                    while (c != null && c.moveToNext()) {
                        String n = c.getString(0);
                        if (n == null) continue;
                        n = n.trim();
                        if (n.isEmpty() || n.matches("[+0-9 ()-]+")) continue;
                        set.add(n);
                        String first = n.split("\\s+")[0];
                        if (first.length() >= 2) set.add(first);
                    }
                } catch (Exception ignored) { }
                final List<String> out = new ArrayList<>(set);
                h.post(new Runnable() {
                    @Override public void run() {
                        names.clear(); names.addAll(out); namesLoading = false;
                        if (mode == 10 && root != null) rebuild();
                    }
                });
            }
        }).start();
    }

    void updateSugs() {
        if (mode != 0 || sugViews[0] == null) return;
        LinkedHashSet<String> out = new LinkedHashSet<>();
        if (sugOn() && !isPassword() && !symbols) {
            String w = currentWord();
            String lw = w.toLowerCase();
            if (w.isEmpty()) {
                if (arabic) { out.add("السلام عليكم"); out.add("إن شاء الله"); out.add("تمام"); }
                else { out.add("I"); out.add("Thanks"); out.add("OK"); }
            } else {
                out.add(w);
                int k = 0;
                for (String n : names) if (n.toLowerCase().startsWith(lw) && n.length() > w.length()) { out.add(n); if (++k >= 2) break; }
                JSONObject m = learned();
                List<String> mine = new ArrayList<>();
                Iterator<String> it = m.keys();
                while (it.hasNext()) { String x = it.next(); if (x.toLowerCase().startsWith(lw) && x.length() > w.length()) mine.add(x); }
                final JSONObject mm = m;
                Collections.sort(mine, (x, y) -> mm.optInt(y) - mm.optInt(x));
                for (int i = 0; i < Math.min(3, mine.size()); i++) out.add(mine.get(i));
                for (String c : (arabic ? COMMON : COMMON_EN)) if (c.startsWith(lw) && c.length() > w.length()) out.add(c);
            }
        }
        sugs.clear();
        String w = currentWord();
        boolean cap = !arabic && (shift || (!w.isEmpty() && Character.isUpperCase(w.charAt(0))));
        for (String x : out) {
            if (sugs.size() >= 3) break;
            if (cap && !x.isEmpty()) x = x.substring(0, 1).toUpperCase() + x.substring(1);
            if (!sugs.contains(x)) sugs.add(x);
        }
        for (int i = 0; i < 3; i++) {
            String t = i < sugs.size() ? sugs.get(i) : "";
            sugViews[i].setText(i == 0 && !w.isEmpty() && t.equals(w) ? "«" + t + "»" : t);
            sugViews[i].setEnabled(!t.isEmpty());
        }
    }

    void sugTap(View v, int idx) {
        if (idx >= sugs.size()) return;
        tap(v);
        InputConnection ic = getCurrentInputConnection();
        if (ic == null) return;
        String s = sugs.get(idx);
        String w = currentWord();
        ic.beginBatchEdit();
        if (!w.isEmpty()) ic.deleteSurroundingText(w.length(), 0);
        ic.commitText(s + " ", 1);
        ic.endBatchEdit();
        if (!s.contains(" ")) learnWord(s);
    }

    void namesPanel() {
        final String w = currentWord();
        LinearLayout list = panel(w.isEmpty() ? "👥 أسماء جهات الاتصال — اضغط للإدراج" : "👥 الأسماء اللي تبدأ بـ «" + w + "»");
        if (!hasContacts()) {
            hint(list, "عشان تطلع أسماء جهات الاتصال في الكيبورد والاقتراحات، اسمح للتطبيق يقرأها مرة وحدة.\nالأسماء تبقى في جوالك وما تنرسل لأي مكان 🔒");
            LinearLayout r = hrow();
            list.addView(r);
            action(r, "👥 اسمح بقراءة الأسماء", new View.OnClickListener() { @Override public void onClick(View v) { openApp("contacts"); } });
            return;
        }
        if (names.isEmpty()) { hint(list, namesLoading ? "جاري تحميل الأسماء… ⏳" : "ما لقينا أسماء في جهات الاتصال 🤔"); loadNames(); return; }
        List<String> shown = new ArrayList<>();
        for (String n : names) if (w.isEmpty() || n.toLowerCase().startsWith(w.toLowerCase())) shown.add(n);
        if (shown.isEmpty()) hint(list, "ما فيه اسم يبدأ بهالحروف — امسح الحروف عشان تشوف الكل");
        LinearLayout row = null;
        for (int i = 0; i < Math.min(300, shown.size()); i++) {
            if (i % 2 == 0) { row = hrow(); list.addView(row); }
            final String n = shown.get(i);
            action(row, n, new View.OnClickListener() {
                @Override public void onClick(View v) {
                    tap(v);
                    InputConnection ic = getCurrentInputConnection();
                    String cw = currentWord();
                    if (ic != null && !cw.isEmpty() && n.toLowerCase().startsWith(cw.toLowerCase())) ic.deleteSurroundingText(cw.length(), 0);
                    insert(n + " ");
                }
            });
        }
        if (shown.size() % 2 == 1 && row != null) row.addView(new View(this), new LinearLayout.LayoutParams(0, dp(40), 1));
    }

    // ---------------- ردود سريعة ----------------
    void quickPanel() {
        LinearLayout acts = hrow();
        body.addView(acts);
        action(acts, "➕ احفظ المكتوب كرد سريع", new View.OnClickListener() {
            @Override public void onClick(View v) { if (!isPassword()) pushFront("phrases", fieldText(), 60); rebuild(); }
        });
        LinearLayout list = panel("💬 ردود سريعة — اضغط للإدراج، مطوّل لحذف ردودك");
        JSONArray a = arr("phrases");
        for (int i = 0; i < a.length(); i++) {
            final int idx = i;
            final String s = a.optString(i);
            TextView v = item(list, "⭐ " + s);
            v.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View x) { tap(x); insert(s); } });
            v.setOnLongClickListener(new View.OnLongClickListener() { @Override public boolean onLongClick(View x) { removeAt("phrases", idx); rebuild(); return true; } });
        }
        for (final String s : QUICK) {
            TextView v = item(list, s);
            v.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View x) { tap(x); insert(s); } });
        }
    }

    // ---------------- الحاسبة ----------------
    void calcPanel() {
        calcLabel = new TextView(this);
        calcLabel.setTextColor(txt());
        calcLabel.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        calcLabel.setTypeface(Typeface.MONOSPACE, Typeface.BOLD);
        calcLabel.setGravity(Gravity.LEFT | Gravity.CENTER_VERTICAL);
        calcLabel.setSingleLine(true);
        calcLabel.setEllipsize(TextUtils.TruncateAt.START);
        calcLabel.setPadding(dp(8), 0, dp(8), 0);
        body.addView(calcLabel, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(30)));
        String[][] grid = {{"C", "(", ")", "÷"}, {"7", "8", "9", "×"}, {"4", "5", "6", "−"}, {"1", "2", "3", "+"}, {"%", "0", ".", "⌫"}};
        int keyBg = dark ? 0x66FFFFFF : 0x33FFFFFF, fn = dark ? 0x44000000 : 0x26000000;
        int rh = (int) ((232 * kh() - 30 - 44) / 5);
        for (String[] r : grid) {
            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
            for (final String k : r) {
                boolean op = "÷×−+C()%⌫".contains(k);
                TextView b = btn(k, 20 * Math.min(fs(), 1.15f), op ? fn : keyBg);
                b.setBackground(new InsetDrawable(pill(op ? fn : keyBg, 9), dp(3), dp(2), dp(3), dp(2)));
                b.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View v) { tap(v); calcKey(k); } });
                row.addView(b, new LinearLayout.LayoutParams(0, dp(rh), 1));
            }
            body.addView(row);
        }
        LinearLayout acts = hrow();
        body.addView(acts);
        action(acts, "= أدرج", new View.OnClickListener() { @Override public void onClick(View v) { Double r = Calc.eval(calcExpr); if (r != null) insert(Calc.fmt(r)); } });
        action(acts, "أدرج العملية", new View.OnClickListener() { @Override public void onClick(View v) { Double r = Calc.eval(calcExpr); if (r != null) insert(calcExpr + " = " + Calc.fmt(r)); } });
        action(acts, "+٥٪ ضريبة", new View.OnClickListener() { @Override public void onClick(View v) { Double r = Calc.eval(calcExpr); if (r != null) { calcExpr = Calc.fmt(r * 1.05); showCalc(); } } });
        action(acts, "احسب المكتوب", new View.OnClickListener() {
            @Override public void onClick(View v) {
                String e = lastExpression();
                if (e.isEmpty() || Calc.eval(e) == null) { calcLabel.setText("اكتب عملية مثل 25×4 أول ✍️"); return; }
                calcExpr = e; showCalc();
            }
        });
        showCalc();
    }

    String lastExpression() {
        InputConnection ic = getCurrentInputConnection();
        if (ic == null) return "";
        CharSequence bf = ic.getTextBeforeCursor(80, 0);
        if (bf == null) return "";
        String s = Calc.normalize(bf.toString());
        int i = s.length();
        while (i > 0 && "0123456789.+-×÷*/()% −".indexOf(s.charAt(i - 1)) >= 0) i--;
        return s.substring(i).trim();
    }

    void calcKey(String k) {
        if (k.equals("C")) calcExpr = "";
        else if (k.equals("⌫")) { if (!calcExpr.isEmpty()) calcExpr = calcExpr.substring(0, calcExpr.length() - 1); }
        else calcExpr += k;
        showCalc();
    }

    void showCalc() {
        if (calcLabel == null) return;
        if (calcExpr.isEmpty()) { calcLabel.setText("0"); return; }
        Double r = Calc.eval(calcExpr);
        calcLabel.setText(r != null ? calcExpr + "  =  " + Calc.fmt(r) : calcExpr);
    }

    // ---------------- التاريخ ----------------
    String fmt(String pattern, String loc, Date d) {
        try { return new SimpleDateFormat(pattern, new ULocale(loc)).format(d); } catch (Exception e) { return ""; }
    }

    void proPanel() {
        LinearLayout list = panel("⭐ الكيبورد السحري Pro");
        hint(list, "افتح كل المميزات بشراء مرة وحدة، وتبقى لك للأبد:\n\n🎨 16 خلفية إضافية (العنابي، القهوة، اللبان، الجبل الأخضر، ليلة رمضان…)\n🌐 الترجمة لأكثر من 18 لغة\n✍️ الخطوط المزخرفة\n\nوكل المميزات الحالية تظل مجانية 💜");
        LinearLayout r = hrow();
        list.addView(r);
        action(r, "⭐ افتح Pro", new View.OnClickListener() { @Override public void onClick(View v) { openApp("pro"); } });
    }

    void datePanel() {
        LinearLayout list = panel("📅 اضغط للإدراج");
        Date now = new Date(), tomorrow = new Date(now.getTime() + 86400000L);
        String ar = "ar_OM@numbers=latn", hj = "ar_OM@calendar=islamic-umalqura;numbers=latn";
        String g = fmt("EEEE d MMMM y", ar, now) + "م";
        String hh = fmt("d MMMM y", hj, now) + " هـ";
        String[] items = {g, hh, g + " — " + hh, fmt("dd/MM/yyyy", "en_US", now), fmt("h:mm a", ar, now),
                fmt("EEEE d MMMM y، h:mm a", ar, now), fmt("EEEE, d MMMM yyyy", "en_GB", now), fmt("h:mm a", "en_US", now),
                "بكرة: " + fmt("EEEE d MMMM y", ar, tomorrow) + "م", fmt("yyyy-MM-dd", "en_US", now)};
        for (final String s : items) {
            TextView v = item(list, s);
            v.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View x) { tap(x); insert(s); } });
        }
        hint(list, "التاريخ الهجري حسب تقويم أم القرى، وممكن يختلف يوم عن التقويم الرسمي في عُمان.");
    }

    void h_post(Runnable r, long ms) { h.postDelayed(r, ms); }

    void del() {
        InputConnection ic = getCurrentInputConnection();
        if (ic == null) return;
        CharSequence sel = ic.getSelectedText(0);
        if (sel != null && sel.length() > 0) ic.commitText("", 1);
        else sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL);
    }

    void enter() {
        InputConnection ic = getCurrentInputConnection();
        EditorInfo ei = getCurrentInputEditorInfo();
        if (ic == null) return;
        if (ei != null) {
            int action = ei.imeOptions & EditorInfo.IME_MASK_ACTION;
            boolean noAction = (ei.imeOptions & EditorInfo.IME_FLAG_NO_ENTER_ACTION) != 0;
            boolean multi = (ei.inputType & InputType.TYPE_TEXT_FLAG_MULTI_LINE) != 0;
            if (!noAction && !multi && action != EditorInfo.IME_ACTION_NONE && action != EditorInfo.IME_ACTION_UNSPECIFIED) {
                ic.performEditorAction(action);
                return;
            }
        }
        sendDownUpKeyEvents(KeyEvent.KEYCODE_ENTER);
    }

    // ---------------- أدوات اللوحات ----------------
    LinearLayout panel(String title) {
        TextView t = new TextView(this);
        t.setText(title);
        t.setTextColor(txt());
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setGravity(Gravity.RIGHT);
        t.setPadding(dp(8), 0, dp(8), dp(4));
        body.addView(t);
        ScrollView sv = new ScrollView(this);
        LinearLayout list = new LinearLayout(this);
        list.setOrientation(LinearLayout.VERTICAL);
        sv.addView(list);
        body.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1));
        return list;
    }

    TextView action(LinearLayout parent, String label, View.OnClickListener l) {
        TextView b = btn(label, 14, dark ? 0x55FFFFFF : 0x33FFFFFF);
        b.setPadding(dp(12), 0, dp(12), 0);
        b.setOnClickListener(l);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(40), 1);
        lp.setMargins(dp(3), dp(2), dp(3), dp(4));
        parent.addView(b, lp);
        return b;
    }

    LinearLayout hrow() {
        LinearLayout r = new LinearLayout(this);
        r.setOrientation(LinearLayout.HORIZONTAL);
        r.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        return r;
    }

    TextView item(LinearLayout list, String text) {
        TextView v = new TextView(this);
        v.setText(text);
        v.setTextColor(txt());
        v.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        v.setMaxLines(2);
        v.setEllipsize(TextUtils.TruncateAt.END);
        v.setGravity(Gravity.RIGHT | Gravity.CENTER_VERTICAL);
        v.setTextDirection(View.TEXT_DIRECTION_FIRST_STRONG);
        v.setPadding(dp(12), dp(8), dp(12), dp(8));
        v.setBackground(pill(dark ? 0x55FFFFFF : 0x26FFFFFF, 10));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(dp(4), dp(3), dp(4), dp(3));
        list.addView(v, lp);
        return v;
    }

    void hint(LinearLayout list, String text) {
        TextView v = new TextView(this);
        v.setText(text);
        v.setTextColor(dark ? 0xAA222222 : 0xCCFFFFFF);
        v.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        v.setGravity(Gravity.CENTER);
        v.setPadding(dp(10), dp(18), dp(10), dp(10));
        list.addView(v);
    }

    void insert(String s) {
        InputConnection ic = getCurrentInputConnection();
        if (ic != null) ic.commitText(s, 1);
    }

    String fieldText() {
        InputConnection ic = getCurrentInputConnection();
        if (ic == null) return "";
        ExtractedText et = ic.getExtractedText(new ExtractedTextRequest(), 0);
        if (et != null && et.text != null) return et.text.toString();
        CharSequence a = ic.getTextBeforeCursor(2000, 0), b = ic.getTextAfterCursor(2000, 0);
        return (a == null ? "" : a.toString()) + (b == null ? "" : b.toString());
    }

    void replaceField(String s) {
        InputConnection ic = getCurrentInputConnection();
        if (ic == null) return;
        ic.beginBatchEdit();
        ExtractedText et = ic.getExtractedText(new ExtractedTextRequest(), 0);
        if (et != null && et.text != null) {
            ic.setSelection(0, et.text.length());
        } else {
            CharSequence a = ic.getTextBeforeCursor(2000, 0), b = ic.getTextAfterCursor(2000, 0);
            ic.deleteSurroundingText(a == null ? 0 : a.length(), b == null ? 0 : b.length());
        }
        ic.commitText(s, 1);
        ic.endBatchEdit();
    }

    JSONArray arr(String key) {
        try { return new JSONArray(sp.getString(key, "[]")); } catch (Exception e) { return new JSONArray(); }
    }

    void pushFront(String key, String text, int max) {
        if (text == null) return;
        text = text.trim();
        if (text.isEmpty()) return;
        JSONArray old = arr(key), n = new JSONArray();
        n.put(text);
        for (int i = 0; i < old.length() && n.length() < max; i++) {
            String s = old.optString(i);
            if (!s.equals(text)) n.put(s);
        }
        sp.edit().putString(key, n.toString()).apply();
    }

    void removeAt(String key, int idx) {
        JSONArray old = arr(key), n = new JSONArray();
        for (int i = 0; i < old.length(); i++) if (i != idx) n.put(old.optString(i));
        sp.edit().putString(key, n.toString()).apply();
    }

    // ---------------- الحافظة ----------------
    void saveClipFromSystem() {
        try {
            if (!sp.getBoolean("clipAuto", true) || isPassword()) return;
            ClipData c = cm.getPrimaryClip();
            if (c == null || c.getItemCount() == 0) return;
            CharSequence t = c.getItemAt(0).coerceToText(this);
            if (t == null || t.length() == 0 || t.length() > 5000) return;
            pushFront("clips", t.toString(), 40);
            if (mode == 1 && root != null) h.post(new Runnable() { @Override public void run() { rebuild(); } });
        } catch (Exception ignored) { }
    }

    void clipsPanel() {
        saveClipFromSystem();
        LinearLayout acts = hrow();
        body.addView(acts);
        action(acts, "➕ احفظ النص المكتوب", new View.OnClickListener() {
            @Override public void onClick(View v) { if (!isPassword()) pushFront("clips", fieldText(), 40); rebuild(); }
        });
        action(acts, "🗑️ مسح الكل", new View.OnClickListener() {
            @Override public void onClick(View v) { sp.edit().putString("clips", "[]").apply(); rebuild(); }
        });
        LinearLayout list = panel("📋 الحافظة — اضغط للإدراج، اضغط مطوّل للحذف");
        JSONArray a = arr("clips");
        if (a.length() == 0) hint(list, "أي نص تنسخه يتحفظ هنا تلقائيًا ✨");
        for (int i = 0; i < a.length(); i++) {
            final int idx = i;
            final String s = a.optString(i);
            TextView v = item(list, s);
            v.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View x) { tap(x); insert(s); } });
            v.setOnLongClickListener(new View.OnLongClickListener() { @Override public boolean onLongClick(View x) { removeAt("clips", idx); rebuild(); return true; } });
        }
    }

    // ---------------- المفكرة ----------------
    void notesPanel() {
        LinearLayout acts = hrow();
        body.addView(acts);
        action(acts, "➕ احفظ كملاحظة", new View.OnClickListener() {
            @Override public void onClick(View v) { if (!isPassword()) pushFront("notes", fieldText(), 200); rebuild(); }
        });
        action(acts, "📱 افتح المفكرة", new View.OnClickListener() {
            @Override public void onClick(View v) { openApp("notes"); }
        });
        LinearLayout list = panel("📝 ملاحظاتي — اضغط للإدراج، اضغط مطوّل للحذف");
        JSONArray a = arr("notes");
        if (a.length() == 0) hint(list, "اكتب ملاحظاتك في التطبيق، أو اكتب هنا واضغط «احفظ كملاحظة»");
        for (int i = 0; i < a.length(); i++) {
            final int idx = i;
            final String s = a.optString(i);
            TextView v = item(list, s);
            v.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View x) { tap(x); insert(s); } });
            v.setOnLongClickListener(new View.OnLongClickListener() { @Override public boolean onLongClick(View x) { removeAt("notes", idx); rebuild(); return true; } });
        }
    }

    void openApp(String page) {
        try {
            Intent i = new Intent(this, MainActivity.class);
            i.putExtra("page", page);
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            startActivity(i);
        } catch (Exception ignored) { }
    }

    // ---------------- الترجمة ----------------
    void translatePanel() {
        final String target = sp.getString("tlang", "en");
        status = new TextView(this);
        status.setTextColor(txt());
        status.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        status.setGravity(Gravity.CENTER);
        status.setPadding(dp(6), 0, dp(6), dp(4));
        status.setText(listening ? "🎙️ تكلّم الحين بالعربي…" : "اكتب واضغط «ترجم»، أو اضغط 🎤 وتكلّم بالعربي");
        LinearLayout acts = hrow();
        body.addView(acts);
        action(acts, "🌍 ترجم المكتوب", new View.OnClickListener() {
            @Override public void onClick(View v) { tap(v); doTranslate(target); }
        });
        action(acts, listening ? "⏹ وقّف" : "🎤 تكلّم", new View.OnClickListener() {
            @Override public void onClick(View v) { tap(v); toggleVoice(target); }
        });
        if (lastVoice != null) action(acts, "🔊 اسمع", new View.OnClickListener() {
            @Override public void onClick(View v) { tap(v); speak(lastVoice, lastVoiceLang); }
        });
        TextView undo = action(acts, "↩️ تراجع", new View.OnClickListener() {
            @Override public void onClick(View v) { if (undoText != null) { replaceField(undoText); undoText = null; status.setText("رجّعنا النص الأصلي ✅"); } }
        });
        undo.setAlpha(undoText == null ? .5f : 1f);
        body.addView(status);
        LinearLayout list = panel("ترجم إلى:");
        LinearLayout row = null;
        for (int i = 0; i < LANGS.length; i++) {
            if (i % 3 == 0) { row = hrow(); list.addView(row); }
            final String code = LANGS[i][0];
            TextView b = action(row, (code.equals(target) ? "✓ " : "") + LANGS[i][1], new View.OnClickListener() {
                @Override public void onClick(View v) { sp.edit().putString("tlang", code).apply(); rebuild(); }
            });
            if (code.equals(target)) b.setBackground(pill(dark ? 0x99FFFFFF : 0x66FFFFFF, 9));
        }
    }

    // ---------------- الترجمة الصوتية: تكلّم بالعربي ← نص ← ترجمة ← تنكتب ----------------
    boolean hasMic() { return checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED; }

    void say(String m) { if (status != null) status.setText(m); }

    void toggleVoice(final String target) {
        if (listening) { try { sr.stopListening(); } catch (Exception ignored) { } say("جاري الترجمة… ⏳"); return; }
        if (isPassword()) { say("ما نترجم في خانات كلمات السر 🔒"); return; }
        if (!hasMic()) { say("اسمح للمايكروفون في التطبيق أول 🎤"); openApp("mic"); return; }
        if (!SpeechRecognizer.isRecognitionAvailable(this)) { say("خدمة تحويل الكلام لنص مو متوفرة في جوالك (ثبّت تطبيق Google)"); return; }
        try { if (sr != null) sr.destroy(); } catch (Exception ignored) { }
        sr = SpeechRecognizer.createSpeechRecognizer(this);
        sr.setRecognitionListener(new RecognitionListener() {
            @Override public void onReadyForSpeech(Bundle b) { say("🎙️ تكلّم الحين بالعربي…"); }
            @Override public void onBeginningOfSpeech() { }
            @Override public void onRmsChanged(float v) { }
            @Override public void onBufferReceived(byte[] b) { }
            @Override public void onEndOfSpeech() { say("جاري الترجمة… ⏳"); }
            @Override public void onError(int e) {
                listening = false;
                String m = "صار خطأ، جرّب مرة ثانية";
                if (e == SpeechRecognizer.ERROR_NO_MATCH || e == SpeechRecognizer.ERROR_SPEECH_TIMEOUT) m = "ما سمعتك 🙉 اضغط 🎤 وتكلّم";
                else if (e == SpeechRecognizer.ERROR_NETWORK || e == SpeechRecognizer.ERROR_NETWORK_TIMEOUT) m = "تأكد من الإنترنت 📶";
                else if (e == SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS) { m = "اسمح للمايكروفون في التطبيق 🎤"; openApp("mic"); }
                if (mode == 3 && root != null) rebuild();
                say(m);
            }
            @Override public void onResults(Bundle r) {
                listening = false;
                ArrayList<String> a = r.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION);
                String heard = (a == null || a.isEmpty()) ? "" : a.get(0).trim();
                if (mode == 3 && root != null) rebuild();
                if (heard.isEmpty()) { say("ما سمعتك 🙉 اضغط 🎤 وتكلّم"); return; }
                voiceTranslate(heard, target);
            }
            @Override public void onPartialResults(Bundle r) {
                ArrayList<String> a = r.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION);
                if (a != null && !a.isEmpty()) say("🎙️ " + a.get(0));
            }
            @Override public void onEvent(int t, Bundle b) { }
        });
        Intent i = new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH);
        i.putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM);
        i.putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ar-SA");
        i.putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true);
        i.putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, getPackageName());
        try {
            sr.startListening(i);
            listening = true;
            if (mode == 3 && root != null) rebuild();
        } catch (Exception e) { listening = false; say("ما قدرنا نشغّل المايكروفون"); }
    }

    void voiceTranslate(final String heard, final String target) {
        if ("ar".equals(target)) { insert(heard + " "); say("✅ انكتب كلامك"); return; }
        say("🗣️ " + heard + " ← جاري الترجمة… ⏳");
        new Thread(new Runnable() {
            @Override public void run() {
                String out = null, err = null;
                try {
                    String q = heard.length() > 480 ? heard.substring(0, 480) : heard;
                    URL u = new URL("https://api.mymemory.translated.net/get?q=" + URLEncoder.encode(q, "UTF-8")
                            + "&langpair=" + URLEncoder.encode("ar|" + target, "UTF-8"));
                    HttpURLConnection c = (HttpURLConnection) u.openConnection();
                    c.setConnectTimeout(8000);
                    c.setReadTimeout(10000);
                    BufferedReader r = new BufferedReader(new InputStreamReader(c.getInputStream(), "UTF-8"));
                    StringBuilder sb = new StringBuilder();
                    String line;
                    while ((line = r.readLine()) != null) sb.append(line);
                    r.close();
                    JSONObject j = new JSONObject(sb.toString());
                    out = j.getJSONObject("responseData").optString("translatedText", null);
                    if (out != null && out.toUpperCase().contains("MYMEMORY WARNING")) { err = "وصلت حد الترجمة اليومي، جرّب بكرة 🙏"; out = null; }
                } catch (Exception e) { err = "تأكد من الإنترنت وحاول مرة ثانية 📶"; }
                final String fOut = out, fErr = err;
                h.post(new Runnable() {
                    @Override public void run() {
                        if (fOut != null && !fOut.isEmpty()) {
                            insert(fOut + " ");
                            lastVoice = fOut; lastVoiceLang = target;
                            if (mode == 3 && root != null) rebuild();
                            say("✅ " + heard);
                        } else say(fErr != null ? fErr : "ما قدرنا نترجم 😕");
                    }
                });
            }
        }).start();
    }

    void speak(final String text, final String lang) {
        if (text == null) return;
        if (tts == null) {
            tts = new TextToSpeech(this, new TextToSpeech.OnInitListener() {
                @Override public void onInit(int st) { if (st == TextToSpeech.SUCCESS) speak(text, lang); else say("القراءة الصوتية مو متوفرة في جوالك"); }
            });
            return;
        }
        String code = lang == null ? "en" : lang.replace("zh-CN", "zh");
        int ok = tts.setLanguage(Locale.forLanguageTag(code));
        if (ok == TextToSpeech.LANG_MISSING_DATA || ok == TextToSpeech.LANG_NOT_SUPPORTED) { say("ما فيه صوت لهاللغة في جوالك 🔇"); return; }
        tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "mk");
    }

    void doTranslate(final String target) {
        final String text = fieldText().trim();
        if (text.isEmpty()) { status.setText("اكتب شي أول ✍️"); return; }
        if (isPassword()) { status.setText("ما نترجم كلمات السر 🔒"); return; }
        status.setText("جاري الترجمة… ⏳");
        final String src = text.matches("(?s).*[\\u0600-\\u06FF].*") ? "ar" : "en";
        new Thread(new Runnable() {
            @Override public void run() {
                String out = null, err = null;
                try {
                    String from = src.equals(target) ? (src.equals("ar") ? "en" : "ar") : src;
                    String q = text.length() > 480 ? text.substring(0, 480) : text;
                    URL u = new URL("https://api.mymemory.translated.net/get?q=" + URLEncoder.encode(q, "UTF-8")
                            + "&langpair=" + URLEncoder.encode(from + "|" + target, "UTF-8"));
                    HttpURLConnection c = (HttpURLConnection) u.openConnection();
                    c.setConnectTimeout(8000);
                    c.setReadTimeout(10000);
                    BufferedReader r = new BufferedReader(new InputStreamReader(c.getInputStream(), "UTF-8"));
                    StringBuilder sb = new StringBuilder();
                    String line;
                    while ((line = r.readLine()) != null) sb.append(line);
                    r.close();
                    JSONObject j = new JSONObject(sb.toString());
                    out = j.getJSONObject("responseData").optString("translatedText", null);
                    if (out != null && out.toUpperCase().contains("MYMEMORY WARNING")) { err = "وصلت حد الترجمة اليومي، جرّب بكرة 🙏"; out = null; }
                } catch (Exception e) { err = "تأكد من الإنترنت وحاول مرة ثانية 📶"; }
                final String fOut = out, fErr = err;
                h.post(new Runnable() {
                    @Override public void run() {
                        if (fOut != null && !fOut.isEmpty()) {
                            undoText = text;
                            replaceField(fOut);
                            if (mode == 3 && root != null) { rebuild(); status.setText("تمت الترجمة ✅"); }
                        } else if (status != null) status.setText(fErr != null ? fErr : "ما قدرنا نترجم 😕");
                    }
                });
            }
        }).start();
    }

    // ---------------- التواصل ----------------
    void socialPanel() {
        LinearLayout list = panel("🔗 حساباتي — اضغط لإرسال الرابط، مطوّل لفتحه");
        JSONObject links;
        try { links = new JSONObject(sp.getString("links", "{}")); } catch (Exception e) { links = new JSONObject(); }
        LinearLayout row = null;
        int n = 0;
        for (String[] s : SOCIAL) {
            final String val = links.optString(s[0], "").trim();
            if (val.isEmpty()) continue;
            final String url = link(s, val);
            if (n % 2 == 0) { row = hrow(); list.addView(row); }
            n++;
            TextView b = action(row, s[1] + " " + s[2], new View.OnClickListener() {
                @Override public void onClick(View v) { tap(v); insert(url); }
            });
            b.setOnLongClickListener(new View.OnLongClickListener() {
                @Override public boolean onLongClick(View v) {
                    try { Intent i = new Intent(Intent.ACTION_VIEW, Uri.parse(url)); i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK); startActivity(i); } catch (Exception ignored) { }
                    return true;
                }
            });
        }
        if (n % 2 == 1 && row != null) {
            View sp2 = new View(this);
            row.addView(sp2, new LinearLayout.LayoutParams(0, dp(40), 1));
        }
        if (n == 0) hint(list, "ما أضفت حساباتك للحين");
        LinearLayout acts = hrow();
        list.addView(acts);
        action(acts, "⚙️ أضف / عدّل حساباتي", new View.OnClickListener() {
            @Override public void onClick(View v) { openApp("links"); }
        });
    }

    static String link(String[] s, String val) {
        if (val.startsWith("http")) return val;
        String v = val.replace("@", "").trim();
        if (s[0].equals("wa")) v = v.replaceAll("[^0-9]", "");
        if (s[0].equals("web")) return "https://" + v;
        return s[3] + v;
    }

    // ---------------- الخلفيات ----------------
    void themesPanel() {
        LinearLayout list = panel("🎨 المظهر والإعدادات");
        LinearLayout tg = hrow();
        list.addView(tg);
        action(tg, (sugOn() ? "✅" : "⬜️") + " الاقتراحات", new View.OnClickListener() { @Override public void onClick(View v) { sp.edit().putBoolean("suggest", !sugOn()).apply(); rebuild(); } });
        action(tg, (learnOn() ? "✅" : "⬜️") + " تعلّم كلماتي", new View.OnClickListener() { @Override public void onClick(View v) { sp.edit().putBoolean("learn", !learnOn()).apply(); rebuild(); } });
        action(tg, (hapticOn() ? "✅" : "⬜️") + " اهتزاز", new View.OnClickListener() { @Override public void onClick(View v) { sp.edit().putBoolean("haptic", !hapticOn()).apply(); rebuild(); } });
        LinearLayout tg2 = hrow();
        list.addView(tg2);
        action(tg2, "🧹 امسح الكلمات المتعلَّمة (" + learned().length() + ")", new View.OnClickListener() { @Override public void onClick(View v) { sp.edit().remove("words").apply(); rebuild(); } });
        sizeRow(list, "🔠 حجم الخط", "fontSize");
        sizeRow(list, "📏 حجم الكيبورد", "kbHeight");
        TextView tt = new TextView(this);
        tt.setText("الخلفيات");
        tt.setTextColor(txt());
        tt.setTypeface(Typeface.DEFAULT_BOLD);
        tt.setGravity(Gravity.RIGHT);
        tt.setPadding(dp(8), dp(6), dp(8), dp(2));
        list.addView(tt);
        int cur = sp.getInt("theme", 0);
        LinearLayout row = null;
        for (int i = 0; i < THEMES.length; i++) {
            if (i % 3 == 0) { row = hrow(); list.addView(row); }
            final int idx = i;
            TextView b = new TextView(this);
            b.setText((i == cur ? "✓ " : "") + (!pro() && i >= FREE_THEMES ? "🔒 " : "") + THEME_NAMES[i]);
            b.setTextColor(THEMES[i][2] == 1 ? 0xFF222222 : Color.WHITE);
            b.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            b.setGravity(Gravity.CENTER);
            GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR, new int[]{THEMES[i][0], THEMES[i][1]});
            g.setCornerRadius(dp(12));
            if (i == cur) g.setStroke(dp(3), Color.WHITE);
            b.setBackground(g);
            b.setOnClickListener(new View.OnClickListener() {
                @Override public void onClick(View v) {
                    if (!pro() && idx >= FREE_THEMES) { mode = 98; rebuild(); return; }
                    sp.edit().putInt("theme", idx).apply(); rebuild();
                }
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(52), 1);
            lp.setMargins(dp(4), dp(4), dp(4), dp(4));
            row.addView(b, lp);
        }
    }

    void sizeRow(LinearLayout list, String title, final String key) {
        TextView t = new TextView(this);
        t.setText(title);
        t.setTextColor(txt());
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        t.setGravity(Gravity.RIGHT);
        t.setPadding(dp(8), dp(2), dp(8), 0);
        list.addView(t);
        LinearLayout row = hrow();
        list.addView(row);
        int cur = sp.getInt(key, 1);
        for (int i = 0; i < SCALES.length; i++) {
            final int idx = i;
            TextView b = action(row, (i == cur ? "✓ " : "") + SCALE_NAMES[i], new View.OnClickListener() {
                @Override public void onClick(View v) { sp.edit().putInt(key, idx).apply(); rebuild(); }
            });
            if (i == cur) b.setBackground(pill(dark ? 0x99FFFFFF : 0x66FFFFFF, 9));
        }
    }

    // ---------------- الخطوط المزخرفة ----------------
    static final String[] FONT_NAMES = {"𝐁𝐨𝐥𝐝 عريض", "𝓢𝓬𝓻𝓲𝓹𝓽 مزخرف", "𝔻𝕠𝕦𝕓𝕝𝕖 مفرّغ", "𝕱𝖗𝖆𝖐𝖙𝖚𝖗 قوطي", "𝙼𝚘𝚗𝚘 آلة كاتبة",
            "Ⓒⓘⓡⓒⓛⓔ دوائر", "𝘐𝘵𝘢𝘭𝘪𝘤 مائل", "عـــربـــي ممدود", "عَّرَّبَّيَّ مشكّل", "꧁ إطار ملكي ꧂", "★彡 نجوم 彡★",
            "『 أقواس 』", "♡ قلوب ♡", "𓆩 فراشة 𓆪", "⚡ برق ⚡"};

    static String mapLatin(String s, int A, int a, int d, int[][] exc) {
        StringBuilder b = new StringBuilder();
        int i = 0;
        while (i < s.length()) {
            int c = s.codePointAt(i);
            i += Character.charCount(c);
            int o = c;
            if (exc != null) for (int[] e : exc) if (e[0] == c) { o = e[1]; break; }
            if (o == c) {
                if (c >= 'A' && c <= 'Z' && A > 0) o = A + (c - 'A');
                else if (c >= 'a' && c <= 'z' && a > 0) o = a + (c - 'a');
                else if (c >= '0' && c <= '9' && d > 0) o = d + (c - '0');
            }
            b.appendCodePoint(o);
        }
        return b.toString();
    }

    static boolean arLetter(char c) { return c >= 0x0621 && c <= 0x064A; }
    static boolean joinsNext(char c) { return arLetter(c) && "اأإآدذرزوؤءةى".indexOf(c) < 0; }

    static String styled(int st, String s) {
        switch (st) {
            case 0: return mapLatin(s, 0x1D400, 0x1D41A, 0x1D7CE, null);
            case 1: return mapLatin(s, 0x1D4D0, 0x1D4EA, 0x1D7CE, null);
            case 2: return mapLatin(s, 0x1D538, 0x1D552, 0x1D7D8, new int[][]{{'C', 0x2102}, {'H', 0x210D}, {'N', 0x2115}, {'P', 0x2119}, {'Q', 0x211A}, {'R', 0x211D}, {'Z', 0x2124}});
            case 3: return mapLatin(s, 0x1D56C, 0x1D586, 0x1D7CE, null);
            case 4: return mapLatin(s, 0x1D670, 0x1D68A, 0x1D7F6, null);
            case 5: return mapLatin(s, 0x24B6, 0x24D0, 0, new int[][]{{'0', 0x24EA}, {'1', 0x2460}, {'2', 0x2461}, {'3', 0x2462}, {'4', 0x2463}, {'5', 0x2464}, {'6', 0x2465}, {'7', 0x2466}, {'8', 0x2467}, {'9', 0x2468}});
            case 6: return mapLatin(s, 0x1D434, 0x1D44E, 0, new int[][]{{'h', 0x210E}});
            case 7: {
                StringBuilder b = new StringBuilder();
                for (int i = 0; i < s.length(); i++) {
                    char c = s.charAt(i);
                    b.append(c);
                    if (joinsNext(c) && i + 1 < s.length() && arLetter(s.charAt(i + 1))) b.append("ـــ");
                }
                return b.toString();
            }
            case 8: {
                StringBuilder b = new StringBuilder();
                for (int i = 0; i < s.length(); i++) {
                    char c = s.charAt(i);
                    b.append(c);
                    if (arLetter(c) && c != 'ء') b.append("َّ");
                }
                return b.toString();
            }
            case 9: return "꧁ " + s + " ꧂";
            case 10: return "★彡 " + s + " 彡★";
            case 11: return "『 " + s + " 』";
            case 12: return "♡ " + s + " ♡";
            case 13: return "𓆩 " + s + " 𓆪";
            case 14: return "⚡ " + s + " ⚡";
        }
        return s;
    }

    void fontsPanel() {
        final String cur = fieldText();
        final String sample = cur.trim().isEmpty() ? "سالم Salem 2026" : (cur.length() > 40 ? cur.substring(0, 40) + "…" : cur);
        LinearLayout acts = hrow();
        body.addView(acts);
        TextView undo = action(acts, "↩️ تراجع", new View.OnClickListener() {
            @Override public void onClick(View v) { if (undoText != null) { replaceField(undoText); undoText = null; rebuild(); } }
        });
        undo.setAlpha(undoText == null ? .5f : 1f);
        LinearLayout list = panel("✍️ اكتب، واختر الخط — يتحوّل النص المكتوب كله");
        for (int i = 0; i < FONT_NAMES.length; i++) {
            final int st = i;
            TextView v = item(list, FONT_NAMES[i] + "   ·   " + styled(i, sample));
            v.setOnClickListener(new View.OnClickListener() {
                @Override public void onClick(View x) {
                    tap(x);
                    String t = fieldText();
                    if (t.trim().isEmpty() || isPassword()) return;
                    undoText = t;
                    replaceField(styled(st, t));
                    rebuild();
                }
            });
        }
    }

    // ---------------- الإيموجي ----------------
    void emojiPanel() {
        LinearLayout list = panel("😊 إيموجي");
        String[] e = EMOJI.split(" ");
        LinearLayout row = null;
        for (int i = 0; i < e.length; i++) {
            if (i % 8 == 0) { row = new LinearLayout(this); row.setOrientation(LinearLayout.HORIZONTAL); list.addView(row); }
            final String s = e[i];
            TextView b = btn(s, 24, 0x00000000);
            b.setOnClickListener(new View.OnClickListener() { @Override public void onClick(View v) { tap(v); insert(s); } });
            row.addView(b, new LinearLayout.LayoutParams(0, dp(44), 1));
        }
        LinearLayout acts = hrow();
        list.addView(acts);
        action(acts, "⌫ حذف", new View.OnClickListener() { @Override public void onClick(View v) { tap(v); del(); } });
        action(acts, "مسافة", new View.OnClickListener() { @Override public void onClick(View v) { tap(v); insert(" "); } });
    }

    /** حاسبة بسيطة: + − × ÷ ( ) % والأرقام العربية */
    static final class Calc {
        static String normalize(String in) {
            StringBuilder b = new StringBuilder();
            for (int i = 0; i < in.length(); i++) {
                char c = in.charAt(i);
                if (c >= 0x0660 && c <= 0x0669) b.append((char) ('0' + (c - 0x0660)));
                else if (c >= 0x06F0 && c <= 0x06F9) b.append((char) ('0' + (c - 0x06F0)));
                else if (c == '٫') b.append('.');
                else b.append(c);
            }
            return b.toString();
        }

        String s; int i;

        static Double eval(String in) {
            Calc c = new Calc();
            c.s = normalize(in).replace(" ", "");
            c.i = 0;
            if (c.s.isEmpty()) return null;
            try {
                Double v = c.expr();
                return (v != null && c.i == c.s.length()) ? v : null;
            } catch (Exception e) { return null; }
        }

        char peek() { return i < s.length() ? s.charAt(i) : 0; }
        static boolean sub(char c) { return c == '-' || c == '−'; }
        static boolean mul(char c) { return c == '×' || c == '*' || c == 'x'; }
        static boolean div(char c) { return c == '÷' || c == '/'; }

        Double number() {
            int st = i;
            while (i < s.length() && (Character.isDigit(s.charAt(i)) || s.charAt(i) == '.')) i++;
            if (st == i) return null;
            try { return Double.parseDouble(s.substring(st, i)); } catch (Exception e) { return null; }
        }

        Double factor() {
            char c = peek();
            if (c == 0) return null;
            Double v;
            if (sub(c)) { i++; Double f = factor(); return f == null ? null : -f; }
            if (c == '+') { i++; return factor(); }
            if (c == '(') { i++; v = expr(); if (peek() == ')') i++; }
            else v = number();
            while (v != null && peek() == '%') { i++; v = v / 100; }
            return v;
        }

        Double term() {
            Double v = factor();
            if (v == null) return null;
            while (mul(peek()) || div(peek())) {
                char op = peek(); i++;
                Double r = factor();
                if (r == null) return null;
                if (mul(op)) v = v * r; else { if (r == 0) return null; v = v / r; }
            }
            return v;
        }

        Double expr() {
            Double v = term();
            if (v == null) return null;
            while (peek() == '+' || sub(peek())) {
                char op = peek(); i++;
                Double r = term();
                if (r == null) return null;
                v = op == '+' ? v + r : v - r;
            }
            return v;
        }

        static String fmt(double v) {
            if (Double.isNaN(v) || Double.isInfinite(v)) return "—";
            if (Math.abs(v - Math.rint(v)) < 1e-9 && Math.abs(v) < 1e15) return String.valueOf((long) Math.rint(v));
            String t = String.format(java.util.Locale.US, "%.6f", v);
            while (t.endsWith("0")) t = t.substring(0, t.length() - 1);
            if (t.endsWith(".")) t = t.substring(0, t.length() - 1);
            return t;
        }
    }
}
