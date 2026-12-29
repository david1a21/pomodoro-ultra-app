package com.zhu.ultra.pomodoro;

/** 紧凑小号小组件（2×2）：只剩阶段、倒计时与细进度条。 */
public class PomoWidgetSmall extends PomoWidgetProvider {
    @Override protected int layoutId(){ return R.layout.widget_pomo_small; }
    @Override protected int kind(){ return 0; }
}
