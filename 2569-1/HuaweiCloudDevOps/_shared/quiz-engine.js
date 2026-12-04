/* ============================================================
   1) สารบัญอัตโนมัติ + ไฮไลต์หัวข้อที่กำลังอ่าน
   ============================================================ */
(function(){
  var list = document.getElementById('toclist');
  if(!list) return;
  var heads = document.querySelectorAll('main h2[id], main h3[id]');
  var links = [];
  heads.forEach(function(h){
    var li = document.createElement('li');
    var a  = document.createElement('a');
    a.href = '#' + h.id;
    a.textContent = h.textContent.replace(/\s+/g,' ').trim();
    if(h.tagName === 'H3') a.className = 'sub';
    li.appendChild(a); list.appendChild(li);
    links.push({a:a, el:h});
  });
  function sync(){
    var y = window.scrollY + 90, cur = null;
    links.forEach(function(o){ if(o.el.offsetTop <= y) cur = o; });
    links.forEach(function(o){ o.a.classList.toggle('active', o === cur); });
  }
  var ticking = false;
  window.addEventListener('scroll', function(){
    if(ticking) return; ticking = true;
    requestAnimationFrame(function(){ sync(); ticking = false; });
  }, {passive:true});
  sync();

  var btn = document.getElementById('tocbtn'), nav = document.getElementById('toc');
  if(btn){
    if(window.matchMedia('(max-width:1000px)').matches) nav.classList.add('collapsed');
    btn.addEventListener('click', function(){ nav.classList.toggle('collapsed'); });
    list.addEventListener('click', function(e){
      if(e.target.tagName === 'A' && window.matchMedia('(max-width:1000px)').matches)
        nav.classList.add('collapsed');
    });
  }
})();

/* ============================================================
   2) แถบ progress การอ่าน + ปุ่มขึ้นบน
   ============================================================ */
(function(){
  var bar = document.getElementById('progress'), top = document.getElementById('top');
  function upd(){
    var h = document.documentElement;
    var max = h.scrollHeight - h.clientHeight;
    var pct = max > 0 ? (window.scrollY / max) * 100 : 0;
    bar.style.width = Math.min(100, Math.max(0, pct)) + '%';
    top.classList.toggle('show', window.scrollY > 700);
  }
  window.addEventListener('scroll', upd, {passive:true});
  window.addEventListener('resize', upd);
  top.addEventListener('click', function(){ window.scrollTo({top:0, behavior:'smooth'}); });
  upd();
})();

/* ============================================================
   3) ตัววาด Gantt chart — สเกลตรงตามเวลาจริง 100%
      spec = { total, blocks:[{p,s,e,cut?,idle?}], ticks:[...],
               spans:[{s,e,label}], desc:"..." }
   ============================================================ */
var PCOLOR = {A:'--pA',B:'--pB',C:'--pC',D:'--pD',E:'--pE',F:'--pF',
              P1:'--pA',P2:'--pB',P3:'--pC',P4:'--pD',P5:'--pE',T1:'--pA',T2:'--pB'};
function pcolor(p){ return 'var(' + (PCOLOR[p] || '--pA') + ')'; }

function drawGantt(host){
  var spec = JSON.parse(host.querySelector('script[type="application/json"]').textContent);
  var total = spec.total, pct = function(v){ return (v / total * 100) + '%'; };

  var inner = document.createElement('div'); inner.className = 'gantt-inner';

  var bar = document.createElement('div'); bar.className = 'gantt-bar';
  var seen = [];
  spec.blocks.forEach(function(b){
    var d = document.createElement('div');
    d.className = 'gantt-blk' + (b.cut ? ' cut' : '') + (b.idle ? ' idle' : '');
    d.style.left = pct(b.s); d.style.width = pct(b.e - b.s);
    if(!b.idle){ d.style.background = pcolor(b.p); if(seen.indexOf(b.p) < 0) seen.push(b.p); }
    d.textContent = b.idle ? 'ว่าง' : b.p;
    d.title = (b.idle ? 'CPU ว่าง' : b.p) + ' : T=' + b.s + ' ถึง T=' + b.e;
    bar.appendChild(d);
  });
  inner.appendChild(bar);

  var axis = document.createElement('div'); axis.className = 'gantt-axis';
  spec.ticks.forEach(function(t){
    var s = document.createElement('span'); s.className = 'gantt-tick';
    s.style.left = pct(t); s.textContent = t;
    axis.appendChild(s);
  });
  inner.appendChild(axis);

  (spec.spans || []).forEach(function(sp){
    var row = document.createElement('div'); row.className = 'gantt-span';
    var e = document.createElement('div'); e.className = 'sp';
    e.style.left = pct(sp.s); e.style.width = pct(sp.e - sp.s);
    var lb = document.createElement('span'); lb.textContent = sp.label;
    e.appendChild(lb); row.appendChild(e); inner.appendChild(row);
  });

  var scroll = document.createElement('div'); scroll.className = 'gantt-scroll';
  scroll.appendChild(inner);
  host.insertBefore(scroll, host.firstChild);

  if(seen.length > 1){
    var lg = document.createElement('div'); lg.className = 'legend';
    seen.forEach(function(p){
      var s = document.createElement('span');
      s.innerHTML = '<i style="background:' + pcolor(p) + '"></i>' + p;
      lg.appendChild(s);
    });
    host.appendChild(lg);
  }
  if(spec.desc){
    var d = document.createElement('p'); d.className = 'gantt-desc'; d.innerHTML = spec.desc;
    host.appendChild(d);
  }
  if(spec.title){
    var t = document.createElement('p'); t.className = 'gantt-title'; t.textContent = spec.title;
    host.insertBefore(t, host.firstChild);
  }
}

/* ============================================================
   4) เครื่องมือ Quiz — vanilla JS ล้วน ไม่มี framework ไม่มี storage
   ============================================================ */
var KEYS = ['ก','ข','ค','ง','จ'];

function buildQuiz(host){
  var data = JSON.parse(host.querySelector('script[type="application/json"]').textContent);
  var state = {answered:0, correct:0, total:data.questions.length};

  var head = document.createElement('div'); head.className = 'quiz-head';
  var h = document.createElement('h4'); h.textContent = '📝 ' + (data.title || 'ตรวจความเข้าใจ');
  var sc = document.createElement('div'); sc.className = 'quiz-score';
  sc.textContent = 'ตอบแล้ว 0 / ' + state.total;
  head.appendChild(h); head.appendChild(sc); host.appendChild(head);

  function bump(ok){
    state.answered++; if(ok) state.correct++;
    if(state.answered < state.total){
      sc.textContent = 'ตอบแล้ว ' + state.answered + ' / ' + state.total;
    } else {
      sc.classList.add('done');
      sc.textContent = 'คะแนนชุดนี้ ' + state.correct + ' / ' + state.total +
                       ' (' + Math.round(state.correct / state.total * 100) + '%)';
      msg.textContent = state.correct === state.total
        ? 'ครบถ้วนถูกหมด — ไปหัวข้อถัดไปได้เลย'
        : (state.correct >= state.total * 0.6
            ? 'พอไปได้ แต่ลองอ่านเฉลยข้อที่ผิดอีกรอบก่อนไปต่อ'
            : 'ยังไม่ผ่าน แนะนำให้กลับไปอ่านหัวข้อนี้ใหม่แล้วกด "ลองใหม่"');
    }
  }

  data.questions.forEach(function(q, qi){
    var item = document.createElement('div'); item.className = 'qitem';

    var tag = document.createElement('span'); tag.className = 'qtag';
    tag.textContent = q.type === 'num' ? 'ข้อคำนวณ' : (q.type === 'tf' ? 'ถูก / ผิด' : 'เลือกตอบ');
    item.appendChild(tag);

    var qt = document.createElement('p'); qt.className = 'qtext';
    qt.innerHTML = '<span class="qn">' + (qi + 1) + '.</span>' + q.q;
    item.appendChild(qt);

    var fb = document.createElement('div'); fb.className = 'fb';

    if(q.type === 'num'){
      var row = document.createElement('div'); row.className = 'numrow';
      var inp = document.createElement('input');
      inp.type = 'text'; inp.inputMode = 'decimal'; inp.placeholder = 'ใส่ตัวเลข';
      inp.setAttribute('aria-label', 'คำตอบข้อ ' + (qi + 1));
      var go = document.createElement('button'); go.className = 'btn'; go.type = 'button'; go.textContent = 'ตรวจคำตอบ';
      row.appendChild(inp);
      if(q.unit){ var u = document.createElement('span'); u.className = 'unit'; u.textContent = q.unit; row.appendChild(u); }
      row.appendChild(go);
      item.appendChild(row); item.appendChild(fb);

      var check = function(){
        var raw = inp.value.trim().replace(/,/g,'');
        if(raw === '') { inp.focus(); return; }
        var v = parseFloat(raw);
        var ok = !isNaN(v) && Math.abs(v - q.answer) <= (q.tol || 0);
        inp.disabled = true; go.disabled = true; go.classList.add('ghost');
        fb.className = 'fb show ' + (ok ? 'good' : 'bad');
        fb.innerHTML = '<span class="verdict">' + (ok ? '✓ ถูกต้อง' : '✗ ยังไม่ถูก — คำตอบคือ ' + q.answer) + '</span>' +
                       '<p>' + q.explain + '</p>' +
                       (!ok && q.wrongHint ? '<div class="why"><p><b>ที่มักพลาดกัน:</b> ' + q.wrongHint + '</p></div>' : '');
        bump(ok);
      };
      go.addEventListener('click', check);
      inp.addEventListener('keydown', function(e){ if(e.key === 'Enter') check(); });

    } else {
      var opts = document.createElement('div'); opts.className = 'opts';
      var btns = [];
      q.options.forEach(function(o, oi){
        var b = document.createElement('button');
        b.className = 'opt'; b.type = 'button';
        b.innerHTML = '<span class="k">' + KEYS[oi] + '.</span><span class="tx">' + o.t + '</span>';
        b.addEventListener('click', function(){
          btns.forEach(function(x){ x.disabled = true; });
          var ok = (oi === q.correct);
          b.classList.add('pick');
          btns.forEach(function(x, xi){
            if(xi === q.correct) x.classList.add('right');
            else if(xi === oi)   x.classList.add('wrong');
            if(xi === q.correct || xi === oi){
              var m = document.createElement('span'); m.className = 'mark';
              m.textContent = (xi === q.correct) ? '✓' : '✗';
              x.appendChild(m);
            }
          });
          var html = '<span class="verdict">' + (ok ? '✓ ถูกต้อง' : '✗ ยังไม่ถูก') + '</span>';
          html += '<p><b>ทำไมข้อ ' + KEYS[q.correct] + ' ถูก:</b> ' + q.options[q.correct].why + '</p>';
          if(!ok) html += '<div class="why"><p><b>ทำไมข้อ ' + KEYS[oi] + ' ที่คุณเลือกถึงผิด:</b> ' + q.options[oi].why + '</p></div>';
          if(q.note) html += '<div class="why"><p>' + q.note + '</p></div>';
          fb.className = 'fb show ' + (ok ? 'good' : 'bad');
          fb.innerHTML = html;
          bump(ok);
        });
        btns.push(b); opts.appendChild(b);
      });
      item.appendChild(opts); item.appendChild(fb);
    }
    host.appendChild(item);
  });

  var foot = document.createElement('div'); foot.className = 'quiz-foot';
  var msg = document.createElement('span'); msg.className = 'quiz-msg';
  msg.textContent = 'กดเลือกคำตอบแล้วจะเฉลยทันที';
  var again = document.createElement('button');
  again.className = 'btn ghost'; again.type = 'button'; again.textContent = '↻ ลองใหม่';
  again.addEventListener('click', function(){
    host.innerHTML = ''; host.appendChild(raw); buildQuiz(host);
    host.scrollIntoView({behavior:'smooth', block:'start'});
  });
  foot.appendChild(msg); foot.appendChild(again); host.appendChild(foot);

  var raw = host.querySelector('script[type="application/json"]');
}

/* ============================================================
   5) Flashcard deck — พลิกดูคำตอบได้ (vanilla JS, ไม่มี localStorage)
      data = { title, cards:[{front, back}] }
   ============================================================ */
function shuffleArr(arr){
  for(var i = arr.length - 1; i > 0; i--){
    var j = Math.floor(Math.random() * (i + 1));
    var t = arr[i]; arr[i] = arr[j]; arr[j] = t;
  }
  return arr;
}

function buildFlashdeck(host){
  var data = JSON.parse(host.querySelector('script[type="application/json"]').textContent);
  var order = data.cards.map(function(_, i){ return i; });
  var idx = 0;

  var head = document.createElement('div'); head.className = 'flash-head';
  var h = document.createElement('h4'); h.textContent = '🗂️ ' + (data.title || 'Flashcard');
  var count = document.createElement('div'); count.className = 'flash-count';
  head.appendChild(h); head.appendChild(count); host.appendChild(head);

  var stage = document.createElement('div'); stage.className = 'flash-stage';
  var card = document.createElement('div'); card.className = 'flash-card';
  card.setAttribute('role', 'button');
  card.setAttribute('tabindex', '0');
  var inner = document.createElement('div'); inner.className = 'flash-card-inner';

  var front = document.createElement('div'); front.className = 'flash-face flash-front';
  var frontTag = document.createElement('span'); frontTag.className = 'flash-tag'; frontTag.textContent = 'คำศัพท์ / คำถาม';
  var frontTxt = document.createElement('div'); frontTxt.className = 'flash-txt';
  var frontHint = document.createElement('div'); frontHint.className = 'flash-hint'; frontHint.textContent = 'แตะเพื่อดูคำตอบ';
  front.appendChild(frontTag); front.appendChild(frontTxt); front.appendChild(frontHint);

  var back = document.createElement('div'); back.className = 'flash-face flash-back';
  var backTag = document.createElement('span'); backTag.className = 'flash-tag'; backTag.textContent = 'คำตอบ / คำอธิบาย';
  var backTxt = document.createElement('div'); backTxt.className = 'flash-txt';
  var backHint = document.createElement('div'); backHint.className = 'flash-hint'; backHint.textContent = 'แตะเพื่อกลับด้าน';
  back.appendChild(backTag); back.appendChild(backTxt); back.appendChild(backHint);

  inner.appendChild(front); inner.appendChild(back);
  card.appendChild(inner); stage.appendChild(card); host.appendChild(stage);

  var ctrl = document.createElement('div'); ctrl.className = 'flash-controls';
  var prev = document.createElement('button'); prev.className = 'btn ghost'; prev.type = 'button'; prev.textContent = '← ก่อนหน้า';
  var flip = document.createElement('button'); flip.className = 'btn ghost'; flip.type = 'button'; flip.textContent = 'พลิกการ์ด';
  var next = document.createElement('button'); next.className = 'btn ghost'; next.type = 'button'; next.textContent = 'ถัดไป →';
  var shuf = document.createElement('button'); shuf.className = 'btn'; shuf.type = 'button'; shuf.textContent = '🔀 สับไพ่ใหม่';
  ctrl.appendChild(prev); ctrl.appendChild(flip); ctrl.appendChild(next); ctrl.appendChild(shuf);
  host.appendChild(ctrl);

  function render(){
    var c = data.cards[order[idx]];
    card.classList.remove('flipped');
    frontTxt.innerHTML = c.front;
    backTxt.innerHTML = c.back;
    count.textContent = 'ใบที่ ' + (idx + 1) + '/' + data.cards.length;
  }
  function go(step){
    idx = (idx + step + order.length) % order.length;
    render();
  }
  card.addEventListener('click', function(){ card.classList.toggle('flipped'); });
  card.addEventListener('keydown', function(e){
    if(e.key === 'Enter' || e.key === ' '){ e.preventDefault(); card.classList.toggle('flipped'); }
  });
  flip.addEventListener('click', function(){ card.classList.toggle('flipped'); });
  prev.addEventListener('click', function(){ go(-1); });
  next.addEventListener('click', function(){ go(1); });
  shuf.addEventListener('click', function(){ shuffleArr(order); idx = 0; render(); });

  render();
}

document.addEventListener('DOMContentLoaded', function(){
  document.querySelectorAll('.gantt[data-gantt]').forEach(drawGantt);
  document.querySelectorAll('.quiz[data-quiz]').forEach(buildQuiz);
  document.querySelectorAll('.flashdeck[data-flashcards]').forEach(buildFlashdeck);
});
