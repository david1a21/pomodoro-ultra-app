package com.zhu.ultra.pomodoro;

import android.content.Context;
import android.webkit.JavascriptInterface;
import org.json.JSONObject;

/** WebView → 原生：把当前计时状态同步给桌面小组件（由 MainActivity 以 AndroidWidget 名称注入）。 */
public class WidgetBridge {
    private final Context ctx;
    public WidgetBridge(Context c){ this.ctx = c.getApplicationContext(); }

    @JavascriptInterface
    public void update(String json){
        try{
            JSONObject o = new JSONObject(json == null ? "{}" : json);
            PomoWidgetProvider.saveAndPush(ctx, o);
        }catch(Exception ignored){}
    }
}
