package com.techlights.magickeyboard;

import android.content.Context;
import android.content.Intent;
import android.Manifest;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.provider.Settings;
import android.view.inputmethod.InputMethodManager;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

/** جسر بين التطبيق والكيبورد: نفس الإعدادات (magic_kb) + فتح إعدادات لوحات المفاتيح */
@CapacitorPlugin(name = "MagicKb")
public class MagicKbPlugin extends Plugin {

    SharedPreferences sp() { return getContext().getSharedPreferences(MagicKeyboardService.PREFS, Context.MODE_PRIVATE); }

    @PluginMethod
    public void status(PluginCall call) {
        String me = getContext().getPackageName() + "/" + MagicKeyboardService.class.getName();
        String shortMe = getContext().getPackageName() + "/.MagicKeyboardService";
        String enabled = Settings.Secure.getString(getContext().getContentResolver(), Settings.Secure.ENABLED_INPUT_METHODS);
        String current = Settings.Secure.getString(getContext().getContentResolver(), Settings.Secure.DEFAULT_INPUT_METHOD);
        JSObject r = new JSObject();
        r.put("enabled", enabled != null && (enabled.contains(me) || enabled.contains(shortMe)));
        r.put("selected", current != null && (current.equals(me) || current.equals(shortMe)));
        call.resolve(r);
    }

    @PluginMethod
    public void openSettings(PluginCall call) {
        Intent i = new Intent(Settings.ACTION_INPUT_METHOD_SETTINGS);
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        getContext().startActivity(i);
        call.resolve();
    }

    @PluginMethod
    public void picker(PluginCall call) {
        InputMethodManager imm = (InputMethodManager) getContext().getSystemService(Context.INPUT_METHOD_SERVICE);
        if (imm != null) imm.showInputMethodPicker();
        call.resolve();
    }

    @PluginMethod
    public void get(PluginCall call) {
        String key = call.getString("key", "");
        JSObject r = new JSObject();
        if ("theme".equals(key) || "fontSize".equals(key) || "kbHeight".equals(key)) r.put("value", String.valueOf(sp().getInt(key, "theme".equals(key) ? 0 : 1)));
        else if ("clipAuto".equals(key)) r.put("value", String.valueOf(sp().getBoolean("clipAuto", true)));
        else r.put("value", sp().getString(key, null));
        call.resolve(r);
    }

    @PluginMethod
    public void set(PluginCall call) {
        String key = call.getString("key", "");
        String val = call.getString("value", "");
        SharedPreferences.Editor e = sp().edit();
        if ("theme".equals(key) || "fontSize".equals(key) || "kbHeight".equals(key)) { try { e.putInt(key, Integer.parseInt(val)); } catch (Exception ignored) { } }
        else if ("clipAuto".equals(key)) e.putBoolean("clipAuto", "true".equals(val));
        else e.putString(key, val);
        e.apply();
        call.resolve();
    }

    @PluginMethod
    public void contacts(PluginCall call) {
        boolean ok = getContext().checkSelfPermission(Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED;
        if (!ok && getActivity() != null && call.getBoolean("ask", false)) {
            getActivity().requestPermissions(new String[]{Manifest.permission.READ_CONTACTS}, 77);
        }
        JSObject r = new JSObject();
        r.put("granted", ok);
        call.resolve(r);
    }

    @PluginMethod
    public void page(PluginCall call) {
        JSObject r = new JSObject();
        String p = null;
        if (getActivity() != null && getActivity().getIntent() != null) {
            p = getActivity().getIntent().getStringExtra("page");
            getActivity().getIntent().removeExtra("page");
        }
        r.put("page", p);
        call.resolve(r);
    }
}
