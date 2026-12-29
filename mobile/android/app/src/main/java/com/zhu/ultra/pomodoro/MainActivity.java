package com.zhu.ultra.pomodoro;

import android.os.Bundle;
import android.webkit.WebView;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        registerPlugin(SystemBarsPlugin.class);
        registerPlugin(AppIconPlugin.class);
        registerPlugin(WatchBridgePlugin.class);
        registerPlugin(MiFitPlugin.class);
        super.onCreate(savedInstanceState);
        try{ bridge.getWebView().addJavascriptInterface(new WidgetBridge(this), "AndroidWidget"); bridge.getWebView().setBackgroundColor(0); }catch(Exception ignored){}
    }

    private boolean backPending = false;

    private void defaultBack() {
        super.onBackPressed();
    }

    @Override
    public void onBackPressed() {
        if (backPending) return;
        try {
            if (bridge != null && bridge.getWebView() != null) {
                WebView wv = bridge.getWebView();
                backPending = true;
                wv.evaluateJavascript("(function(){try{return !!(window.studyNativeBack&&window.studyNativeBack());}catch(e){return false;}})()", value -> {
                    backPending = false;
                    if ("true".equals(value)) return;
                    defaultBack();
                });
                return;
            }
        } catch (Exception ignored) {
            backPending = false;
        }
        defaultBack();
    }
}
