package com.techlights.magickeyboard;

import android.content.Intent;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(MagicKbPlugin.class);
        super.onCreate(savedInstanceState);
    }

    // لما الكيبورد يفتح التطبيق على صفحة معيّنة (المفكرة / حساباتي)
    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        String p = intent.getStringExtra("page");
        if (p != null && getBridge() != null) {
            getBridge().eval("window.mkOpen && window.mkOpen('" + p.replaceAll("[^a-z]", "") + "')", null);
        }
    }
}
