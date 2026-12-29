/* 热更新兜底：早期单文件模板漏掉 #meWatch，导致手表桥和运动心率面板没有挂载点。
   必须内联在 app.js 之前执行，让 app.js 的「我的」页折叠分组初始化能扫描到卡片。 */
(function () {
  'use strict';
  if (window.__watchCardRestoreV1) return;
  window.__watchCardRestoreV1 = 1;

  function buildCard() {
    var card = document.createElement('div');
    card.className = 'card tight';
    card.id = 'meWatch';
    card.style.display = 'none';
    card.innerHTML =
      '<div class="sec-head"><h2>⌚ 手表同步</h2><span id="watchBadge">未连接</span></div>' +
      '<div class="tiny muted cloud-note">Redmi Watch 5 上的「专注一下」快应用，会通过小米穿戴通道把完成的番茄传进这里的统计；这里改的专注时长、短休/长休、长休间隔、每日目标、自动开始与震动开关也会同步到手表。需要手机装了小米运动健康并和手表保持连接。</div>' +
      '<div class="me-btns">' +
        '<button class="btn-ghost" id="watchConnect" type="button">连接手表</button>' +
        '<button class="btn-ghost" id="watchPushCfg" type="button">下发当前设置</button>' +
      '</div>' +
      '<div class="tiny muted cloud-state" id="watchState">等待连接…</div>';
    return card;
  }

  function ensureWatchCard() {
    try {
      if (document.getElementById('meWatch')) return true;
      var me = document.getElementById('v-me');
      if (!me) return false;
      var card = buildCard();
      var anchor = document.getElementById('meCloud') || document.getElementById('meUpdate') ||
        document.getElementById('meData') || document.getElementById('meAppear');
      if (anchor && anchor.parentNode === me) anchor.parentNode.insertBefore(card, anchor);
      else me.appendChild(card);
      return true;
    } catch (e) {
      return false;
    }
  }

  if (!ensureWatchCard()) {
    document.addEventListener('DOMContentLoaded', ensureWatchCard);
    document.addEventListener('readystatechange', ensureWatchCard);
    var n = 0;
    var timer = setInterval(function () {
      n++;
      if (ensureWatchCard() || n > 40) clearInterval(timer);
    }, 250);
  }
})();
