
/* ================= 小米运动记录心率 → 专注记录匹配（Android 原生云授权） ================= */
(function(){
  'use strict';
  if(window.__sportHrSyncV1) return;
  window.__sportHrSyncV1=1;
  var PANEL_ID='sportHrPanelV2';
  var LEGACY_PANEL_ID='sportHrPanelV1';
  var SYNC_DAYS=30;
  // 小米私有心率接口按 7 天窗口分页，且开始侧存在桶边界；JS 只取 5 天硬上限，
  // 给原生层前后扩边和不同账号的服务端限制留余量，避免整段被判为时间范围无效。
  var CHUNK_MS=5*24*3600*1000;
  var MERGE_GAP_MS=3*24*3600*1000;
  var MIN_BPM=35, MAX_BPM=230;
  var MIN_VALID_MS=Date.UTC(2020,0,1);

  function cap(){ return window.Capacitor||null; }
  function nativePlugin(){
    try{
      var C=cap(); if(!C) return null;
      if(C.Plugins && C.Plugins.MiSport) return C.Plugins.MiSport;
      if(typeof C.registerPlugin==='function') return C.registerPlugin('MiSport');
    }catch(e){}
    return null;
  }
  function isAndroid(){
    try{ var C=cap(); return !!(C && (C.getPlatform?C.getPlatform()==='android':/android/i.test(navigator.userAgent))); }
    catch(e){ return /android/i.test(navigator.userAgent); }
  }
  function store(){ return window.__pomoultraSportStore||null; }
  function num(v,d){ v=Number(v); return isFinite(v)?v:(d||0); }
  function clamp(v,a,b){ return Math.max(a,Math.min(b,v)); }
  function overlap(aS,aE,bS,bE){ return Math.max(0,Math.min(aE,bE)-Math.max(aS,bS)); }
  function validHr(v){ v=num(v,0); return v>=MIN_BPM&&v<=MAX_BPM; }
  // 手机番茄记录是 13 位毫秒；部分手表/导入字段可能是 10 位秒或 16 位微秒。
  // 不能再用“数字很大”直接当毫秒，否则会把 1970 年或远未来区间发给小米。
  function toEpochMs(v){
    v=num(v,0);
    if(!v) return 0;
    var abs=Math.abs(v);
    if(abs>0 && abs<1e11) return Math.round(v*1000);
    if(abs>=1e14) return Math.round(v/1000);
    return Math.round(v);
  }
  function fmtTime(ms){
    try{
      var d=new Date(ms);
      function p(n){ return String(n).padStart(2,'0'); }
      return d.getFullYear()+'-'+p(d.getMonth()+1)+'-'+p(d.getDate())+' '+p(d.getHours())+':'+p(d.getMinutes());
    }catch(e){ return String(ms); }
  }

  function sessionRange(s){
    if(!s) return null;
    var nowMs=Date.now()+5*60*1000;
    var end=toEpochMs(s.endAt||s.ts||s.updatedAt);
    var start=toEpochMs(s.startAt);
    var mins=num(s.min||s.duration||0);
    if(end>nowMs) end=nowMs;
    if((!start || start<MIN_VALID_MS || end<=start) && end>=MIN_VALID_MS && mins>0){
      start=end-Math.round(mins*60000);
    }
    if(!start || !end || start<MIN_VALID_MS || end<MIN_VALID_MS || end<=start || end>nowMs){
      var day=String(s.day||'');
      var hour=num(s.hour,-1);
      if(day && hour>=0 && hour<=23 && mins>0){
        var day0=Date.parse(day+'T00:00:00');
        if(isFinite(day0)){
          start=day0+Math.round(hour*3600*1000);
          end=start+Math.round(mins*60000);
        }
      }
    }
    if(!start || !end || start<MIN_VALID_MS || end<=start || end>nowMs) return null;
    if(end-start>6*3600*1000) return null;
    return {start:start,end:end};
  }
  function isBreakSession(s){
    if(!s) return false;
    if(s.isBreak===true || s.countAsFocus===false || s.kind==='break' || s.type==='break' || s.sessionType==='break' || s.phase==='break') return true;
    var mode=String(s.mode||'');
    var modeName=String(s.modeName||'');
    if(/^(short|long|break|rest|shortbreak|longbreak|short_rest|long_rest)$/i.test(mode)) return true;
    if(/^(short|long|break|rest|shortbreak|longbreak|short break|long break|short rest|long rest)$/i.test(modeName)) return true;
    return /短休息|长休息|短休|长休|休息时段|休息中/.test(modeName);
  }
  function isFocusSession(s){
    if(!s || isBreakSession(s)) return false;
    // 不按手机/电脑/手表/手动补录来源过滤，也不强制要求 min 字段；
    // 只有 startAt/endAt 的电脑端记录同样可参与，无法还原区间时由 sessionRange 跳过。
    return true;
  }
  function chunksFor(sessions){
    var ranges=sessions.map(function(s){ return {s:s,r:sessionRange(s)}; })
      .filter(function(x){ return x.r; })
      .sort(function(a,b){ return a.r.start-b.r.start; });
    var chunks=[], cur=null;
    function openChunk(x){
      cur={start:x.r.start,end:x.r.end,items:[x]};
      chunks.push(cur);
    }
    ranges.forEach(function(x){
      var hitSpan=cur ? Math.max(cur.end,x.r.end)-cur.start : 0;
      var farGap=cur && x.r.start>cur.end+MERGE_GAP_MS;
      var tooWide=cur && (x.r.start<cur.start || hitSpan>CHUNK_MS);
      if(!cur || farGap || tooWide){
        openChunk(x);
      }else{
        cur.end=Math.max(cur.end,x.r.end);
        cur.items.push(x);
      }
    });
    return chunks;
  }
  function bestSport(sports,start,end){
    var best=null, bestOv=0;
    (sports||[]).forEach(function(w){
      var ws=num(w.start), we=num(w.end);
      if(!ws || !we) return;
      var ov=overlap(start,end,ws,we);
      if(ov>bestOv){ bestOv=ov; best=w; }
    });
    return best?{w:best,overlap:bestOv}:null;
  }
  function averageSamples(samples,start,end){
    var sum=0,n=0,max=0,min=0, kept=[], firstT=0, lastT=0;
    (samples||[]).forEach(function(p){
      var t=num(p&&(p.t||p.time),0), v=num(p&&(p.v||p.bpm||p.hr),0);
      if(t<start || t>end || !validHr(v)) return;
      sum+=v; n++; max=Math.max(max,v); min=min?Math.min(min,v):v;
      if(!firstT || t<firstT) firstT=t;
      if(t>lastT) lastT=t;
      if(kept.length<500) kept.push({t:t,v:Math.round(v)});
    });
    if(n<3) return null;
    return {avg:Math.round(sum/n),max:Math.round(max),min:Math.round(min||max),n:n,samples:kept,firstT:firstT,lastT:lastT};
  }
  function buildPatch(item, samples, sports){
    var s=item.s, r=item.r;
    // 已有手表实时/手动心率时不覆盖；运动云只补空缺，避免把更高频的真机数据冲掉。
    if(validHr(s.hrAvg) || num(s.hrN,0)>0) return null;
    var hit=bestSport(sports,r.start,r.end);
    var focusLen=r.end-r.start;
    var coverage=hit?clamp(hit.overlap/focusLen,0,1):0;
    var stat=averageSamples(samples,r.start,r.end);
    var patch=null;

    if(stat && hit && coverage>=0.25){
      patch={
        hrAvg:stat.avg,hrMax:stat.max,hrMin:stat.min,hrN:stat.n,hrSamples:stat.samples,
        hrAt:Date.now(),hrSource:'sport_cloud',hrCoverage:Math.round(coverage*100),
        hrSportType:String(hit.w.type||'运动'),hrSportId:String(hit.w.id||''),hrSportApprox:0
      };
    }else if(hit && coverage>=0.8 && validHr(hit.w.avg)){
      patch={
        hrAvg:Math.round(hit.w.avg),
        hrMax:validHr(hit.w.max)?Math.round(hit.w.max):Math.round(hit.w.avg),
        hrMin:validHr(hit.w.min)?Math.round(hit.w.min):Math.round(hit.w.avg),
        hrN:0,hrAt:Date.now(),hrSource:'sport_summary',hrCoverage:Math.round(coverage*100),
        hrSportType:String(hit.w.type||'运动'),hrSportId:String(hit.w.id||''),hrSportApprox:1
      };
    }else if(stat && !hit){
      /* 云端有专注时段的心率点、但没匹配到运动记录（如自由活动被小米归到别的类型或窗口外）：
         只要专注区间内有 ≥3 个有效心率点，也按专注时段心率点补全，避免白读一遍。 */
      var span=Math.max(0,stat.lastT-stat.firstT);
      patch={
        hrAvg:stat.avg,hrMax:stat.max,hrMin:stat.min,hrN:stat.n,hrSamples:stat.samples,
        hrAt:Date.now(),hrSource:'focus_hr_window',
        hrCoverage:Math.round(clamp(span/focusLen,0,1)*100),
        hrSportType:'专注时段心率',hrSportId:'',hrSportApprox:1
      };
    }
    if(!patch) return null;
    return {id:s.id,patch:patch};
  }

  function setState(msg,tone){
    var el=document.getElementById('sportHrStateV2');
    if(!el) return;
    el.textContent=msg||'';
    el.dataset.tone=tone||'';
  }
  function toast(msg){ try{ if(typeof window.toast==='function') window.toast(msg); }catch(e){} }

  function delay(ms){ return new Promise(function(r){ setTimeout(r,ms); }); }

  async function openLoginPage(P,url){
    // 内置 WebView 对小米 longPolling 授权页的移动端布局兼容异常；
    // 已发布 APK 自带 openUrl，优先交给系统浏览器/自定义标签页，登录态由原生轮询收回。
    if(P.openUrl){
      try{ await P.openUrl({url:url}); return 'browser'; }catch(e){}
    }
    if(P.openLogin){
      await P.openLogin({url:url});
      return 'webview';
    }
    throw new Error('当前安装包没有可用的浏览器打开能力，请安装新版 APK');
  }

  async function ensureLogin(P){
    var st=await P.status();
    if(st && st.connected) return true;
    setState('正在打开小米账号授权…','wait');
    var begin=await P.beginLogin();
    if(!begin || !begin.ok) throw new Error((begin&&begin.message)||'无法发起小米登录');
    var where=await openLoginPage(P,begin.loginUrl);
    setState(where==='browser'
      ? '已打开系统浏览器。请完成小米登录与健康授权，再返回本页，会自动继续…'
      : '请在授权页完成小米登录和健康授权，完成后会自动继续…','wait');

    var poll=null, lastMsg='';
    for(var attempt=0; attempt<3; attempt++){
      if(attempt>0){
        setState('仍在等待浏览器授权结果（第 '+(attempt+1)+' 次轮询），完成后请返回 App…','wait');
        await delay(1000);
      }
      poll=await P.pollLogin({lpUrl:begin.lpUrl,deviceId:begin.deviceId});
      if(poll && (poll.ok || poll.needConfirm)) break;
      lastMsg=(poll&&poll.message)||'小米登录未完成';
      if(attempt>=2 || !/超时|网络|中断|timeout|timeout/i.test(lastMsg)) break;
    }
    if(poll && poll.needConfirm && poll.url){
      try{ await openLoginPage(P,poll.url); }catch(e){}
      throw new Error('请先在浏览器完成小米安全确认，然后再次点击连接');
    }
    if(!poll || !poll.ok) throw new Error(lastMsg||'小米登录未完成');
    return true;
  }

  function isTimeRangeError(msg){
    return /时间范围|时间无效|时间间隔|跨度|time[ _-]?range|invalid[ _-]?time|start_time|end_time/i.test(String(msg||''));
  }
  function rangeArgs(start,end){
    // Capacitor 6 原生 getDouble 不接收 JSON Long；整毫秒会被解析成 Long 并退回 0。
    // 加 0.5ms 让桥接层按 Double 传递，原生转 long 后时间几乎不变。
    return {startMs:start+0.5,endMs:end+0.5};
  }
  async function callRange(P,start,end){
    var args=rangeArgs(start,end);
    var res=await P.fetchRangeHr(args);
    if(res && !res.ok && res.code==='AUTH'){
      await ensureLogin(P);
      res=await P.fetchRangeHr(rangeArgs(start,end));
    }
    return res;
  }
  function absorbResponse(c,res,patches,acc,warnings){
    var samples=res.samples||[], sports=res.sports||[];
    acc.samples+=num(res.sampleCount,samples.length);
    acc.sports+=num(res.sportCount,sports.length);
    if(res.sampleWarning) warnings.push('心率采样：'+res.sampleWarning);
    if(res.sportWarning) warnings.push('运动记录：'+res.sportWarning);
    c.items.forEach(function(x){
      var got=buildPatch(x,samples,sports);
      if(got) patches[got.id]=got.patch;
    });
  }

  async function syncRecent(){
    var P=nativePlugin(), ST=store();
    if(!P) throw new Error('当前安装包不包含运动云同步插件，请安装新版 APK');
    if(!ST) throw new Error('专注记录尚未加载完成，请稍后再试');
    await ensureLogin(P);
    if(typeof window.__pomoultraCloudSyncNow==='function'){
      setState('正在合并手机、电脑和手表同步过来的专注记录…','wait');
      try{ await window.__pomoultraCloudSyncNow(); }catch(e){}
    }
    var all=ST.list().filter(isFocusSession);
    var cutoff=Date.now()-SYNC_DAYS*24*3600*1000;
    var recent=all.filter(function(s){ var r=sessionRange(s); return r && r.end>=cutoff; });
    var chunks=chunksFor(recent);
    if(!chunks.length){ setState('最近 30 天没有可还原开始/结束时间的专注记录（休息段不参与匹配）。','muted'); return; }
    var patches={}, warnings=[], acc={samples:0,sports:0}, skipped=0;
    for(var i=0;i<chunks.length;i++){
      var c=chunks[i];
      if(!c || c.start<MIN_VALID_MS || c.end<=c.start || c.end-c.start>CHUNK_MS+6*3600*1000){
        skipped++;
        continue;
      }
      setState('正在同步第 '+(i+1)+'/'+chunks.length+' 段运动心率（小米接口较慢，请稍候）…','wait');
      var res=null;
      try{ res=await callRange(P,c.start,c.end); }
      catch(e){ res={ok:false,message:(e&&e.message)||String(e)}; }

      if((!res || !res.ok) && isTimeRangeError(res&&res.message) && c.items.length>1){
        var blockMsg=(res&&res.message)||'时间范围无效';
        warnings.push('合并区间被小米拒绝，已改为按单次专注读取：'+blockMsg);
        for(var j=0;j<c.items.length;j++){
          var x=c.items[j], one={start:x.r.start,end:x.r.end,items:[x]};
          setState('合并时间块被拒绝，正在按单次专注重试（'+(j+1)+'/'+c.items.length+'）…','wait');
          var oneRes=null;
          try{ oneRes=await callRange(P,one.start,one.end); }
          catch(e){ oneRes={ok:false,message:(e&&e.message)||String(e)}; }
          if(oneRes && oneRes.ok){
            absorbResponse(one,oneRes,patches,acc,warnings);
          }else{
            warnings.push(fmtTime(one.start)+'～'+fmtTime(one.end)+'：'+((oneRes&&oneRes.message)||'读取失败'));
          }
          if(j<c.items.length-1) await delay(350);
        }
      }else if(!res || !res.ok){
        var msg=(res&&res.message)||'运动心率读取失败';
        throw new Error(msg+'（区间 '+fmtTime(c.start)+' 至 '+fmtTime(c.end)+'）');
      }else{
        absorbResponse(c,res,patches,acc,warnings);
      }
      if(i<chunks.length-1) await delay(700);
    }
    var n=ST.apply(patches);
    var tail=warnings.length ? '；小米部分接口提示：'+warnings[0] : '';
    if(n>0){
      if(typeof window.__pomoultraCloudSyncNow==='function'){
        setState('正在把匹配到的心率同步到云端…','wait');
        try{ await window.__pomoultraCloudSyncNow(); }catch(e){}
      }
      var doneText=acc.sports>0
        ? ('读取 '+acc.sports+' 条运动记录、'+acc.samples+' 个心率点，补全 '+n+' 次专注')
        : ('未匹配到运动记录，已用专注时段 '+acc.samples+' 个心率点补全 '+n+' 次专注');
      setState('完成：'+doneText+'。1.5 秒后刷新页面…'+tail,'ok');
      toast('已匹配 '+n+' 次专注心率');
      setTimeout(function(){ try{ location.reload(); }catch(e){} },1600);
    }else if(warnings.length){
      setState('本次没有写入心率。小米返回：'+warnings[warnings.length-1],'err');
    }else{
      setState('同步完成：读取 '+acc.sports+' 条运动记录、'+acc.samples+' 个心率点，但专注时段内有效心率点不足（至少需要 3 个、且运动/心率时间要覆盖专注时段）。','muted');
    }
  }

  function injectStyle(){
    if(document.getElementById('sportHrStyleV1')) return;
    var st=document.createElement('style');
    st.id='sportHrStyleV1';
    st.textContent=[
      '#meWatch .sport-hr-panel{margin:12px 0 2px;padding:13px 13px 12px;border-radius:18px;background:var(--track);border:1px solid var(--line);box-sizing:border-box}',
      '#meWatch .sport-hr-panel .sport-hr-title{padding:0 0 5px;font-size:13px;font-weight:900;color:var(--text);line-height:1.4}',
      '#meWatch .sport-hr-panel .sport-hr-desc{font-size:11px;line-height:1.7;color:var(--muted)}',
      '#meWatch .sport-hr-actions{display:grid!important;grid-template-columns:1fr;gap:9px;margin:11px 0 0}',
      '#meWatch .sport-hr-btn{width:100%!important;height:auto!important;min-height:44px;padding:11px 14px!important;border-radius:14px!important;font-size:13px!important;line-height:1.35!important;font-weight:850;white-space:normal;word-break:keep-all;box-sizing:border-box;border:1px solid var(--line);background:var(--card2);color:var(--text);box-shadow:0 2px 8px rgba(0,0,0,.06)}',
      '#meWatch .sport-hr-btn.primary{background:color-mix(in srgb,var(--accent) 16%,var(--card2));border-color:color-mix(in srgb,var(--accent) 30%,var(--line));color:var(--text)}',
      '#meWatch .sport-hr-btn:active{transform:scale(.985)}',
      '#meWatch .sport-hr-state{margin-top:9px;padding:9px 10px;border-radius:12px;background:var(--card2);font-size:11px;line-height:1.65;color:var(--muted);word-break:break-word}',
      '#meWatch .sport-hr-state[data-tone="ok"]{color:#1a7a4e;background:rgba(26,122,78,.09)}',
      '#meWatch .sport-hr-state[data-tone="err"]{color:#b4402f;background:rgba(180,64,47,.10)}',
      '#meWatch .sport-hr-state[data-tone="wait"]{color:var(--text);background:color-mix(in srgb,var(--accent) 10%,var(--card2))}'
    ].join('\n');
    document.head.appendChild(st);
  }

  function neutralizeLegacyPanel(card){
    try{
      // 旧内置 sport-sync 与 OTA 新脚本共用 V1 id。旧定时器发现该 id 存在就跳过重建；
      // 因此移除旧 DOM 后放一个不可见哨兵，阻止旧脚本再次把竖排按钮插回来。
      if(card){
        var oldInCard=card.querySelector('#'+LEGACY_PANEL_ID);
        if(oldInCard && !oldInCard.hasAttribute('data-sport-guard')) oldInCard.remove();
      }
      var guard=document.getElementById(LEGACY_PANEL_ID);
      if(!guard){
        guard=document.createElement('div');
        guard.id=LEGACY_PANEL_ID;
        guard.setAttribute('data-sport-guard','1');
        guard.style.display='none';
        guard.hidden=true;
        (document.body||document.documentElement).appendChild(guard);
      }else if(!guard.hasAttribute('data-sport-guard')){
        guard.setAttribute('data-sport-guard','1');
        guard.style.display='none';
        guard.hidden=true;
      }
    }catch(e){}
  }

  function ensurePanel(){
    if(!isAndroid() || !nativePlugin()) return;
    var card=document.getElementById('meWatch');
    if(!card) return;
    neutralizeLegacyPanel(card);
    if(card.querySelector('#'+PANEL_ID)) return;
    injectStyle();
    var html='<div class="sport-hr-panel" id="'+PANEL_ID+'">'+
      '<div class="sport-hr-title">❤ 运动记录心率匹配</div>'+
      '<div class="sport-hr-desc">不区分手机、电脑、手表或手动补录来源：先合并云端记录，再按每条专注的实际时间段匹配平均、最高和最低心率。休息段不参与；已有更高频手表实时心率的记录优先保留，不被云运动摘要覆盖。</div>'+
      '<div class="sport-hr-actions">'+
        '<button type="button" class="sport-hr-btn primary" id="sportHrLoginBtn">连接小米运动健康</button>'+
        '<button type="button" class="sport-hr-btn" id="sportHrSyncBtn">同步近 30 天运动心率</button>'+
      '</div>'+
      '<div class="sport-hr-state" id="sportHrStateV2">运动记录需先在小米运动健康中完成同步。</div>'+
    '</div>';
    var stateAnchor=card.querySelector('#watchState');
    var cfgAnchor=card.querySelector('#watchCfgPanel');
    var btnAnchor=card.querySelector('.me-btns');
    if(stateAnchor) stateAnchor.insertAdjacentHTML('afterend',html);
    else if(cfgAnchor) cfgAnchor.insertAdjacentHTML('afterend',html);
    else if(btnAnchor) btnAnchor.insertAdjacentHTML('afterend',html);
    else card.insertAdjacentHTML('beforeend',html);
    document.getElementById('sportHrLoginBtn').addEventListener('click',async function(){
      try{ var P=nativePlugin(); await ensureLogin(P); setState('已连接，可以同步运动心率。','ok'); toast('小米运动健康已连接'); }
      catch(e){ setState(String(e&&e.message||e),'err'); }
    });
    document.getElementById('sportHrSyncBtn').addEventListener('click',function(){
      syncRecent().catch(function(e){ setState(String(e&&e.message||e),'err'); });
    });
    nativePlugin().status().then(function(st){
      if(st&&st.connected) setState('已授权小米账号。运动记录需先在小米运动健康中完成同步。','muted');
    }).catch(function(){});
  }

  var tries=0;
  var timer=setInterval(function(){
    tries++;
    try{ ensurePanel(); }catch(e){}
    if(document.getElementById(PANEL_ID) || tries>80) clearInterval(timer);
  },800);
  document.addEventListener('visibilitychange',function(){ if(!document.hidden) setTimeout(ensurePanel,300); });
})();
