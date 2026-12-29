package com.zhu.ultra.pomodoro;

import android.graphics.Color;
import android.os.Build;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

/**
 * 让 WebView 内容铺到状态栏下面（透明状态栏），并把状态栏/刘海高度回传给前端，
 * 前端用 --sat 变量给 .app 留出顶部安全区，避免出现一条和页面渐变色不一致的色带。
 */
@CapacitorPlugin(name = "SystemBars")
public class SystemBarsPlugin extends Plugin {

    private int lastImeBottomPx = -1;

    @Override
    public void load() {
        final Window window = getActivity().getWindow();
        getActivity().runOnUiThread(() -> {
            window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                WindowManager.LayoutParams lp = window.getAttributes();
                lp.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
                window.setAttributes(lp);
            }
            window.clearFlags(WindowManager.LayoutParams.FLAG_TRANSLUCENT_STATUS);
            window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS);
            window.setStatusBarColor(Color.TRANSPARENT);
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                window.setStatusBarContrastEnforced(false);
            }
            View decor = window.getDecorView();
            decor.setSystemUiVisibility(decor.getSystemUiVisibility()
                    | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);

            final View content = getActivity().findViewById(android.R.id.content);
            if (content != null) {
                ViewCompat.setOnApplyWindowInsetsListener(content, (v, insets) -> {
                    try {
                        boolean visible = insets.isVisible(WindowInsetsCompat.Type.ime());
                        Insets imeInsets = insets.getInsets(WindowInsetsCompat.Type.ime());
                        int imeBottom = visible ? Math.max(0, imeInsets.bottom) : 0;
                        if (imeBottom != lastImeBottomPx) {
                            lastImeBottomPx = imeBottom;
                            float density = getActivity().getResources().getDisplayMetrics().density;
                            if (density <= 0) density = 1f;
                            JSObject ret = new JSObject();
                            ret.put("visible", imeBottom > 0);
                            ret.put("height", imeBottom / density);
                            ret.put("heightPx", imeBottom);
                            notifyListeners("keyboardChange", ret, true);
                        }
                    } catch (Exception ignored) {
                    }
                    return insets;
                });
                ViewCompat.requestApplyInsets(content);
            }
        });
    }

    /** 返回顶部安全区高度（CSS px，单位 dp 数值），前端写入 --sat。 */
    @PluginMethod
    public void getInsets(final PluginCall call) {
        final View decor = getActivity().getWindow().getDecorView();
        decor.post(() -> {
            float density = getActivity().getResources().getDisplayMetrics().density;
            if (density <= 0) density = 1f;
            int top = 0;
            int bottom = 0;
            int imeBottom = 0;
            boolean imeVisible = false;
            WindowInsetsCompat wi = ViewCompat.getRootWindowInsets(decor);
            if (wi != null) {
                Insets in = wi.getInsets(WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.displayCutout());
                top = in.top;
                bottom = in.bottom;
                imeVisible = wi.isVisible(WindowInsetsCompat.Type.ime());
                if (imeVisible) {
                    imeBottom = wi.getInsets(WindowInsetsCompat.Type.ime()).bottom;
                }
            }
            if (top <= 0) {
                int id = getActivity().getResources().getIdentifier("status_bar_height", "dimen", "android");
                if (id > 0) top = getActivity().getResources().getDimensionPixelSize(id);
            }
            JSObject ret = new JSObject();
            ret.put("top", top > 0 ? top / density : 0);
            ret.put("bottom", bottom > 0 ? bottom / density : 0);
            ret.put("imeVisible", imeVisible);
            ret.put("imeHeight", imeBottom > 0 ? imeBottom / density : 0);
            call.resolve(ret);
        });
    }
}
