package com.techlights.magickeyboard;

import android.content.Context;
import android.content.Intent;
import android.Manifest;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.provider.Settings;
import android.view.inputmethod.InputMethodManager;
import com.android.billingclient.api.AcknowledgePurchaseParams;
import com.android.billingclient.api.BillingClient;
import com.android.billingclient.api.BillingClientStateListener;
import com.android.billingclient.api.BillingFlowParams;
import com.android.billingclient.api.BillingResult;
import com.android.billingclient.api.PendingPurchasesParams;
import com.android.billingclient.api.ProductDetails;
import com.android.billingclient.api.Purchase;
import com.android.billingclient.api.PurchasesUpdatedListener;
import com.android.billingclient.api.QueryProductDetailsParams;
import com.android.billingclient.api.QueryPurchasesParams;
import java.util.Collections;
import java.util.List;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

/** جسر بين التطبيق والكيبورد: نفس الإعدادات (magic_kb) + فتح إعدادات لوحات المفاتيح */
@CapacitorPlugin(name = "MagicKb")
public class MagicKbPlugin extends Plugin {

    // ---------------- الشراء (Google Play Billing) — منتج لمرة وحدة: "pro" ----------------
    static final String PRO_ID = "pro";
    BillingClient billing;
    ProductDetails proDetails;
    boolean connecting = false;

    interface Ready { void run(boolean ok); }

    void withBilling(final Ready r) {
        if (billing == null) {
            billing = BillingClient.newBuilder(getContext())
                    .setListener(new PurchasesUpdatedListener() {
                        @Override public void onPurchasesUpdated(BillingResult br, List<Purchase> list) {
                            if (br.getResponseCode() == BillingClient.BillingResponseCode.OK && list != null) handle(list, true);
                            else if (br.getResponseCode() == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED) restoreQuiet();
                            else if (br.getResponseCode() != BillingClient.BillingResponseCode.USER_CANCELED) notifyPro("err");
                        }
                    })
                    .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                    .build();
        }
        if (billing.isReady()) { r.run(true); return; }
        billing.startConnection(new BillingClientStateListener() {
            @Override public void onBillingSetupFinished(BillingResult br) { r.run(br.getResponseCode() == BillingClient.BillingResponseCode.OK); }
            @Override public void onBillingServiceDisconnected() { }
        });
    }

    void handle(List<Purchase> list, boolean fromBuy) {
        boolean has = false;
        for (Purchase p : list) {
            if (!p.getProducts().contains(PRO_ID)) continue;
            if (p.getPurchaseState() == Purchase.PurchaseState.PURCHASED) {
                has = true;
                if (!p.isAcknowledged()) {
                    billing.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.getPurchaseToken()).build(),
                            br -> { });
                }
            } else if (p.getPurchaseState() == Purchase.PurchaseState.PENDING && fromBuy) notifyPro("pending");
        }
        if (has) { sp().edit().putBoolean("pro", true).apply(); notifyPro("ok"); }
    }

    void notifyPro(String state) {
        JSObject d = new JSObject();
        d.put("state", state);
        d.put("pro", sp().getBoolean("pro", false));
        notifyListeners("pro", d);
    }

    void restoreQuiet() {
        withBilling(ok -> {
            if (!ok) return;
            billing.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build(),
                    (br, list) -> {
                        if (br.getResponseCode() != BillingClient.BillingResponseCode.OK) return;
                        boolean has = false;
                        for (Purchase p : list) if (p.getProducts().contains(PRO_ID) && p.getPurchaseState() == Purchase.PurchaseState.PURCHASED) has = true;
                        sp().edit().putBoolean("pro", has).apply();
                        if (has) handle(list, false); else notifyPro("none");
                    });
        });
    }

    void loadDetails(final Ready r) {
        withBilling(ok -> {
            if (!ok) { r.run(false); return; }
            QueryProductDetailsParams q = QueryProductDetailsParams.newBuilder().setProductList(Collections.singletonList(
                    QueryProductDetailsParams.Product.newBuilder().setProductId(PRO_ID).setProductType(BillingClient.ProductType.INAPP).build())).build();
            billing.queryProductDetailsAsync(q, (br, details) -> {
                if (br.getResponseCode() == BillingClient.BillingResponseCode.OK && details != null && !details.isEmpty()) proDetails = details.get(0);
                r.run(proDetails != null);
            });
        });
    }

    /** حالة Pro + السعر من المتجر */
    @PluginMethod
    public void proStatus(final PluginCall call) {
        loadDetails(ok -> {
            JSObject r = new JSObject();
            r.put("pro", sp().getBoolean("pro", false));
            String price = null;
            if (proDetails != null && proDetails.getOneTimePurchaseOfferDetails() != null) price = proDetails.getOneTimePurchaseOfferDetails().getFormattedPrice();
            r.put("price", price);
            r.put("available", ok);
            call.resolve(r);
        });
        restoreQuiet();
    }

    @PluginMethod
    public void buyPro(final PluginCall call) {
        loadDetails(ok -> {
            if (!ok || getActivity() == null) { call.reject("المتجر مو جاهز، جرّب بعد شوي"); return; }
            final BillingFlowParams fp = BillingFlowParams.newBuilder().setProductDetailsParamsList(Collections.singletonList(
                    BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(proDetails).build())).build();
            getActivity().runOnUiThread(() -> {
                billing.launchBillingFlow(getActivity(), fp);
                call.resolve();
            });
        });
    }

    @PluginMethod
    public void restorePro(PluginCall call) {
        restoreQuiet();
        call.resolve();
    }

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
