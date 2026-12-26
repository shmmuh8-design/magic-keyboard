package com.techlights.magickeyboard;

import android.Manifest;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(MagicKbPlugin.class);
        super.onCreate(savedInstanceState);
        if (getIntent() != null && "contacts".equals(getIntent().getStringExtra("page"))) askContacts();
    }

    /** الكيبورد يطلب قراءة أسماء جهات الاتصال (للاقتراحات فقط، داخل الجوال) */
    void askContacts() {
        if (checkSelfPermission(Manifest.permission.READ_CONTACTS) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[]{Manifest.permission.READ_CONTACTS}, 77);
        }
    }

    // لما الكيبورد يفتح التطبيق على صفحة معيّنة (المفكرة / حساباتي)
    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        String p = intent.getStringExtra("page");
        if ("contacts".equals(p)) { askContacts(); return; }
        if (p != null && getBridge() != null) {
            getBridge().eval("window.mkOpen && window.mkOpen('" + p.replaceAll("[^a-z]", "") + "')", null);
        }
    }
}
