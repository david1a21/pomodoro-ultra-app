package com.zhu.ultra.pomodoro;

import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.pm.ShortcutInfo;
import android.content.pm.ShortcutManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.drawable.Icon;
import android.os.Build;
import android.util.Base64;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

@CapacitorPlugin(name = "AppIcon")
public class AppIconPlugin extends Plugin {
    private static final String[] IDS = {"classic", "sakura", "mint", "sky", "lavender", "midnight", "kraft", "minimal", "coffee", "pixel"};
    private static final String[] ALIASES = {"MainActivityClassic", "MainActivitySakura", "MainActivityMint", "MainActivitySky", "MainActivityLavender", "MainActivityMidnight", "MainActivityKraft", "MainActivityMinimal", "MainActivityCoffee", "MainActivityPixel"};

    @PluginMethod
    public void setIcon(PluginCall call) {
        String id = call.getString("id", "classic");
        int idx = -1;
        for (int i = 0; i < IDS.length; i++) if (IDS[i].equals(id)) idx = i;
        if (idx < 0) { call.reject("unknown icon id"); return; }
        try {
            Context ctx = getContext();
            PackageManager pm = ctx.getPackageManager();
            String pkg = ctx.getPackageName();
            for (int i = 0; i < ALIASES.length; i++) {
                ComponentName cn = new ComponentName(pkg, pkg + "." + ALIASES[i]);
                int state = (i == idx) ? PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                                       : PackageManager.COMPONENT_ENABLED_STATE_DISABLED;
                pm.setComponentEnabledSetting(cn, state, PackageManager.DONT_KILL_APP);
            }
            ctx.getSharedPreferences("pomo_icon", Context.MODE_PRIVATE).edit().putString("id", id).apply();
            JSObject r = new JSObject(); r.put("ok", true); r.put("id", id);
            call.resolve(r);
        } catch (Exception e) {
            call.reject("setIcon failed: " + e.getMessage());
        }
    }

    @PluginMethod
    public void getIcon(PluginCall call) {
        SharedPreferences sp = getContext().getSharedPreferences("pomo_icon", Context.MODE_PRIVATE);
        JSObject r = new JSObject(); r.put("id", sp.getString("id", "classic"));
        call.resolve(r);
    }

    @PluginMethod
    public void createShortcut(PluginCall call) {
        if (Build.VERSION.SDK_INT < 26) { call.reject("需要 Android 8.0 及以上系统"); return; }
        try {
            String data = call.getString("dataUrl", "");
            if (data.isEmpty()) { call.reject("缺少图片数据"); return; }
            int comma = data.indexOf(',');
            if (comma >= 0) data = data.substring(comma + 1);
            byte[] bytes = Base64.decode(data, Base64.DEFAULT);
            Bitmap bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.length);
            if (bmp == null) { call.reject("图片解码失败"); return; }
            int side = Math.min(bmp.getWidth(), bmp.getHeight());
            Bitmap square = Bitmap.createScaledBitmap(bmp, 192, 192, true);
            Bitmap rounded = Bitmap.createBitmap(192, 192, Bitmap.Config.ARGB_8888);
            android.graphics.Canvas c = new android.graphics.Canvas(rounded);
            android.graphics.Paint p = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
            p.setColor(0xffffffff);
            c.drawRoundRect(0, 0, 192, 192, 42, 42, p);
            p.setXfermode(new android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.SRC_IN));
            c.drawBitmap(square, 0, 0, p);

            ShortcutManager sm = getContext().getSystemService(ShortcutManager.class);
            if (sm == null) { call.reject("系统不支持快捷方式"); return; }
            Intent intent = new Intent(getContext(), MainActivity.class);
            intent.setAction(Intent.ACTION_MAIN);
            intent.addCategory(Intent.CATEGORY_LAUNCHER);
            intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            ShortcutInfo info = new ShortcutInfo.Builder(getContext(), "pomo_custom_" + System.currentTimeMillis())
                    .setShortLabel("专注一下")
                    .setLongLabel("专注一下 Ultra")
                    .setIcon(Icon.createWithBitmap(rounded))
                    .setIntent(intent)
                    .build();
            boolean ok = sm.requestPinShortcut(info, null);
            JSObject r = new JSObject(); r.put("ok", ok);
            if (ok) call.resolve(r); else call.reject("当前桌面不支持固定快捷方式");
        } catch (Exception e) {
            call.reject("createShortcut failed: " + e.getMessage());
        }
    }
}
