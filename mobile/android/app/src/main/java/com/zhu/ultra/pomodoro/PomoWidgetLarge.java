package com.zhu.ultra.pomodoro;

/** 大号小组件（4×3）：倒计时 + 进度条 + 每日一言 + 小伙伴 + 今日番茄数。 */
public class PomoWidgetLarge extends PomoWidgetProvider {
    @Override protected int layoutId(){ return R.layout.widget_pomo_large; }
    @Override protected int kind(){ return 2; }
}
