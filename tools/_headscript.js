/* 首屏预标记：在样式生效前就把保存的深色主题写回 <html>，
   避免刷新时古文卡先闪一张浅纸（自定义暗色由主脚本继续处理）。 */
(function(){
  try{
    var b=JSON.parse(localStorage.getItem('pomoultra_v1')||'null');
    var st=(b&&b.settings)||{},th=st.theme||'cream';
    var DARK=['night','cyber','starry','aurora','moss','ember','plum','neonmint'];
    var r=document.documentElement;
    r.dataset.theme=th;
    if(DARK.indexOf(th)>=0) r.dataset.dark='1';
  }catch(e){}
})();