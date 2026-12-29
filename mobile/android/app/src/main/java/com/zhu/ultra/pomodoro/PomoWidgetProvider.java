package com.zhu.ultra.pomodoro;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.res.Configuration;
import android.graphics.Color;
import android.os.Build;
import android.os.SystemClock;
import android.view.View;
import android.widget.RemoteViews;
import org.json.JSONObject;

/** 桌面小组件公共逻辑：提供 小 / 中 / 大 三种尺寸，支持应用内设置的外观、每日一言、小伙伴、今日番茄数与进度条。 */
public class PomoWidgetProvider extends AppWidgetProvider {
    public static final String ACTION_REFRESH = "com.zhu.ultra.pomodoro.ACTION_WIDGET_REFRESH";
    private static final String PREFS = "pomo_widget";

    protected int layoutId(){ return R.layout.widget_pomo; }
    protected int kind(){ return 1; } // 0 小 1 中 2 大

    @Override
    public void onUpdate(Context context, AppWidgetManager mgr, int[] ids){
        SharedPreferences sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        for(int id : ids) render(context, mgr, id, sp);
    }

    @Override
    public void onReceive(Context context, Intent intent){
        super.onReceive(context, intent);
        if(intent != null && ACTION_REFRESH.equals(intent.getAction())){
            SharedPreferences sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
            sp.edit().putBoolean("running", false).putInt("remaining", 0).apply();
            refreshAll(context);
        }
    }

    public static void saveAndPush(Context ctx, JSONObject o){
        SharedPreferences sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        SharedPreferences.Editor e = sp.edit();
        boolean running = o.optBoolean("running", false);
        e.putBoolean("running", running);
        e.putInt("remaining", o.optInt("remaining", 0));
        e.putInt("total", Math.max(1, o.optInt("total", 1500)));
        e.putString("label", o.optString("label", "专注"));
        e.putString("phase", o.optString("phase", "FOCUS"));
        e.putLong("endAt", o.optLong("endAt", 0));
        e.putFloat("progress", (float)o.optDouble("progress", 0));
        e.putString("quote", o.optString("quote", ""));
        e.putString("pet", o.optString("pet", "🍅"));
        e.putInt("today", o.optInt("todayToday", 0));
        JSONObject cfg = o.optJSONObject("cfg");
        if(cfg != null){
            e.putString("cTheme", cfg.optString("theme", "auto"));
            e.putBoolean("cQuote", cfg.optBoolean("quote", true));
            e.putBoolean("cPet", cfg.optBoolean("pet", true));
            e.putBoolean("cToday", cfg.optBoolean("today", true));
            e.putBoolean("cProgress", cfg.optBoolean("progress", true));
        }
        e.apply();
        refreshAll(ctx);
        if(running && o.optLong("endAt", 0) > 0){
            try{
                AlarmManager am = (AlarmManager)ctx.getSystemService(Context.ALARM_SERVICE);
                Intent i = new Intent(ctx, PomoWidgetProvider.class).setAction(ACTION_REFRESH);
                int flags = PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE;
                PendingIntent pi = PendingIntent.getBroadcast(ctx, 1001, i, flags);
                if(am != null) am.set(AlarmManager.RTC_WAKEUP, o.optLong("endAt", 0) + 300, pi);
            }catch(Exception ignored){}
        }
    }

    public static void refreshAll(Context ctx){
        try{
            AppWidgetManager mgr = AppWidgetManager.getInstance(ctx);
            SharedPreferences sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
            Class<?>[] cs = new Class<?>[]{ PomoWidgetSmall.class, PomoWidgetProvider.class, PomoWidgetLarge.class };
            for(Class<?> c : cs){
                ComponentName cn = new ComponentName(ctx, c);
                for(int id : mgr.getAppWidgetIds(cn)){
                    if(c == PomoWidgetSmall.class) renderStatic(ctx, mgr, id, sp, R.layout.widget_pomo_small, 0);
                    else if(c == PomoWidgetLarge.class) renderStatic(ctx, mgr, id, sp, R.layout.widget_pomo_large, 2);
                    else renderStatic(ctx, mgr, id, sp, R.layout.widget_pomo, 1);
                }
            }
        }catch(Exception ignored){}
    }

    private void render(Context ctx, AppWidgetManager mgr, int id, SharedPreferences sp){
        renderStatic(ctx, mgr, id, sp, layoutId(), kind());
    }

    private static boolean isDarkCfg(Context ctx, SharedPreferences sp){
        String t = sp.getString("cTheme", "auto");
        if("dark".equals(t)) return true;
        if("light".equals(t)) return false;
        int mode = ctx.getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
        return mode == Configuration.UI_MODE_NIGHT_YES;
    }

    private static void renderStatic(Context ctx, AppWidgetManager mgr, int id, SharedPreferences sp, int layoutId, int kind){
        try{
            RemoteViews v = new RemoteViews(ctx.getPackageName(), layoutId);
            boolean dark = isDarkCfg(ctx, sp);
            boolean running = sp.getBoolean("running", false);
            int remaining = sp.getInt("remaining", 1500);
            int total = Math.max(1, sp.getInt("total", 1500));
            String label = sp.getString("label", "专注");
            String quote = sp.getString("quote", "");
            String pet = sp.getString("pet", "🍅");
            int today = sp.getInt("today", 0);
            boolean showQuote = sp.getBoolean("cQuote", true);
            boolean showPet = sp.getBoolean("cPet", true);
            boolean showToday = sp.getBoolean("cToday", true);
            boolean showProg = sp.getBoolean("cProgress", true);

            int ink = dark ? Color.parseColor("#F5EFE6") : Color.parseColor("#2B2723");
            int muted = dark ? Color.parseColor("#B8AFA3") : Color.parseColor("#8D857B");
            int accent = Color.parseColor(dark ? "#FF9A7C" : "#C2532F");
            int bgRes = dark ? R.drawable.widget_bg_dark : R.drawable.widget_bg;
            try{ v.setInt(R.id.w_root, "setBackgroundResource", bgRes); }catch(Exception ignored){}
            v.setTextColor(R.id.w_label, accent);
            v.setTextColor(R.id.w_state, muted);

            boolean useChrono = running && Build.VERSION.SDK_INT >= 24 && kind != 0;
            int timeId = (kind == 0) ? R.id.w_time_small : R.id.w_time;
            int chronoId = (kind == 0) ? 0 : R.id.w_chrono;

            v.setTextViewText(R.id.w_label, label);
            if(showProg && R.id.w_progress > 0){
                try{
                    v.setViewVisibility(R.id.w_progress, View.VISIBLE);
                    v.setProgressBar(R.id.w_progress, total, Math.max(0, total - remaining), false);
                }catch(Exception ignored){}
            } else { try{ v.setViewVisibility(R.id.w_progress, View.GONE); }catch(Exception ignored){} }

            if(useChrono && chronoId != 0){
                v.setViewVisibility(chronoId, View.VISIBLE);
                v.setTextColor(chronoId, ink);
                v.setChronometer(chronoId, SystemClock.elapsedRealtime() + remaining * 1000L, null, true);
                try{ v.setChronometerCountDown(chronoId, true); }catch(Exception ignored){}
                if(timeId != 0 && timeId != chronoId) v.setViewVisibility(timeId, View.GONE);
            }else{
                if(chronoId != 0) v.setViewVisibility(chronoId, View.GONE);
                v.setTextColor(timeId, ink);
                v.setTextViewText(timeId, String.format("%02d:%02d", Math.max(0, remaining) / 60, Math.max(0, remaining) % 60));
            }
            v.setTextViewText(R.id.w_state, running ? "专注中 · 点一下回来" : "已暂停 · 点一下继续");

            if(kind >= 1){
                int qid = R.id.w_quote;
                boolean qOk = showQuote && quote != null && quote.length() > 0;
                v.setViewVisibility(qid, qOk ? View.VISIBLE : View.GONE);
                if(qOk){ v.setTextViewText(qid, "「" + quote + "」"); v.setTextColor(qid, muted); }
            }
            if(kind >= 1){
                try{
                    int pid = (kind == 2) ? R.id.w_pet_big : R.id.w_pet;
                    int tid = R.id.w_today;
                    boolean petOn = showPet && pet != null && pet.length() > 0;
                    boolean todayOn = showToday;
                    v.setViewVisibility(pid, petOn ? View.VISIBLE : View.GONE);
                    v.setTextViewText(pid, petOn ? pet : "");
                    v.setViewVisibility(tid, todayOn ? View.VISIBLE : View.GONE);
                    v.setTextViewText(tid, todayOn ? ("今日 " + today + " 🍅") : "");
                    v.setTextColor(tid, accent);
                }catch(Exception ignored){}
            }

            Intent open = new Intent(ctx, MainActivity.class);
            open.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            PendingIntent pi = PendingIntent.getActivity(ctx, 1002, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            v.setOnClickPendingIntent(R.id.w_root, pi);
            mgr.updateAppWidget(id, v);
        }catch(Exception ignored){}
    }
}
