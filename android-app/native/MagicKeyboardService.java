package com.techlights.magickeyboard;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.inputmethodservice.InputMethodService;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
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

/**
 * الكيبورد السحري — لوحة مفاتيح عربي/إنجليزي مع:
 * حافظة تلقائية، مفكرة، ترجمة، روابط التواصل، خلفيات ملوّنة، وإيموجي.
 * لا يحفظ ولا يرسل أي شي يكتبه المستخدم — الترجمة فقط لما يضغط زر الترجمة بنفسه.
 */
public class MagicKeyboardService extends InputMethodService {

    static final String PREFS = "magic_kb";

    // الخلفيات — نفس الترتيب في التطبيق (index.html)
    static final int[][] THEMES = {
            {0xFF6A11CB, 0xFF2575FC, 0}, {0xFFFF512F, 0xFFDD2476, 0}, {0xFF00C6FF, 0xFF0072FF, 0},
            {0xFF11998E, 0xFF38EF7D, 0}, {0xFFF7971E, 0xFFFFD200, 1}, {0xFF0F2027, 0xFF2C5364, 0},
            {0xFFEE9CA7, 0xFFFFDDE1, 1}, {0xFF41295A, 0xFF2F0743, 0}, {0xFFFF9966, 0xFFFF5E62, 0},
            {0xFF134E5E, 0xFF71B280, 0}, {0xFFC471F5, 0xFFFA71CD, 0}, {0xFF232526, 0xFF414345, 0}
    };
    static final String[] THEME_NAMES = {"بنفسجي سحري", "غروب", "بحر", "نعناع", "ذهبي", "ليل",
            "وردي", "فضاء", "خوخي", "زمرد", "لافندر", "أسود"};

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

    SharedPreferences sp;
    final Handler h = new Handler(Looper.getMainLooper());
    LinearLayout root, body;
    TextView status;
    int mode = 0; // 0 حروف، 1 حافظة، 2 مفكرة، 3 ترجمة، 4 تواصل، 5 خلفيات، 6 إيموجي
    boolean arabic = true, symbols = false, shift = false, dark = false;
    String undoText = null;
    ClipboardManager cm;
    ClipboardManager.OnPrimaryClipChangedListener clipListener;

    static final float[] SCALES = {0.85f, 1f, 1.15f, 1.3f};
    static final String[] SCALE_NAMES = {"صغير", "وسط", "كبير", "كبير جدًا"};
    float fs() { return SCALES[Math.max(0, Math.min(3, sp.getInt("fontSize", 1)))]; }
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
        super.onDestroy();
    }

    @Override
    public View onCreateInputView() {
        root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        rebuild();
        return root;
    }

    @Override
    public void onStartInputView(EditorInfo info, boolean restarting) {
        super.onStartInputView(info, restarting);
        mode = 0; symbols = false; shift = false; undoText = null;
        int cls = info.inputType & InputType.TYPE_MASK_CLASS;
        if (cls == InputType.TYPE_CLASS_NUMBER || cls == InputType.TYPE_CLASS_PHONE) symbols = true;
        if (root != null) rebuild();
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
        dark = THEMES[t][2] == 1;
        GradientDrawable bg = new GradientDrawable(GradientDrawable.Orientation.TL_BR, new int[]{THEMES[t][0], THEMES[t][1]});
        root.setBackground(bg);
        root.setPadding(dp(3), dp(4), dp(3), dp(6));
        root.addView(toolbar());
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

    View toolbar() {
        LinearLayout bar = new LinearLayout(this);
        bar.setOrientation(LinearLayout.HORIZONTAL);
        bar.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        String[] icons = {"⌨️", "📋", "📝", "🌐", "🔗", "😊", "✍️", "🎨"};
        final int[] modes = {0, 1, 2, 3, 4, 6, 7, 5};
        for (int i = 0; i < icons.length; i++) {
            final int m = modes[i];
            TextView b = btn(icons[i], 18, mode == m ? (dark ? 0x55000000 : 0x55FFFFFF) : 0x00000000);
            b.setOnClickListener(new View.OnClickListener() {
                @Override public void onClick(View v) { tap(v); mode = m; rebuild(); }
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(40), 1);
            lp.setMargins(dp(2), 0, dp(2), dp(4));
            bar.addView(b, lp);
        }
        return bar;
    }

    void tap(View v) { try { v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP); } catch (Exception ignored) { } }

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
            else if (k.equals("⇧")) addKey(row, shift ? "⬆" : k, 1.3f, shift ? 0x88FFFFFF : (dark ? 0x44000000 : 0x26000000), hh, "SHIFT");
            else addKey(row, (shift && !arabic && !symbols) ? k.toUpperCase() : k, 1f, keyBg, hh, null);
        }
        return row;
    }

    void addKey(LinearLayout row, final String label, float weight, int color, int hh, final String action) {
        final TextView k = btn(label, (action == null ? 21 : (label.length() > 3 ? 14 : 18)) * fs(), color);
        if (action == null) k.setTypeface(Typeface.DEFAULT);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp((hh - 6) * kh()), weight);
        lp.setMargins(dp(2), dp(3), dp(2), dp(3));
        row.addView(k, lp);
        if ("DEL".equals(action)) {
            final Runnable rep = new Runnable() {
                @Override public void run() { del(); h_post(this, 60); }
            };
            k.setOnTouchListener(new View.OnTouchListener() {
                @Override public boolean onTouch(View v, MotionEvent e) {
                    if (e.getAction() == MotionEvent.ACTION_DOWN) { tap(v); del(); h.postDelayed(rep, 400); v.setAlpha(.6f); }
                    else if (e.getAction() == MotionEvent.ACTION_UP || e.getAction() == MotionEvent.ACTION_CANCEL) { h.removeCallbacks(rep); v.setAlpha(1f); }
                    return true;
                }
            });
            return;
        }
        k.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) {
                tap(v);
                InputConnection ic = getCurrentInputConnection();
                if (action == null) {
                    if (ic != null) ic.commitText(k.getText().toString(), 1);
                    if (shift) { shift = false; rebuild(); }
                    return;
                }
                switch (action) {
                    case "SPACE": if (ic != null) ic.commitText(" ", 1); break;
                    case "ENTER": enter(); break;
                    case "SYM": symbols = !symbols; rebuild(); break;
                    case "LANG": arabic = !arabic; symbols = false; shift = false; sp.edit().putBoolean("arabic", arabic).apply(); rebuild(); break;
                    case "SHIFT": shift = !shift; rebuild(); break;
                }
            }
        });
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
        status.setText("اكتب رسالتك، اختر اللغة، واضغط «ترجم» 🌍");
        LinearLayout acts = hrow();
        body.addView(acts);
        action(acts, "🌍 ترجم النص المكتوب", new View.OnClickListener() {
            @Override public void onClick(View v) { tap(v); doTranslate(target); }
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
        LinearLayout list = panel("🎨 المظهر");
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
            b.setText((i == cur ? "✓ " : "") + THEME_NAMES[i]);
            b.setTextColor(THEMES[i][2] == 1 ? 0xFF222222 : Color.WHITE);
            b.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            b.setGravity(Gravity.CENTER);
            GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR, new int[]{THEMES[i][0], THEMES[i][1]});
            g.setCornerRadius(dp(12));
            if (i == cur) g.setStroke(dp(3), Color.WHITE);
            b.setBackground(g);
            b.setOnClickListener(new View.OnClickListener() {
                @Override public void onClick(View v) { sp.edit().putInt("theme", idx).apply(); rebuild(); }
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
}
