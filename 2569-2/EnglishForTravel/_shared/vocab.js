/* คำศัพท์: ฟังเสียง, ซ่อนคำแปล, flashcard */
(function(){
  function say(text){
    if(!('speechSynthesis' in window)) return;
    var u = new SpeechSynthesisUtterance(text);
    u.lang = 'en-US'; u.rate = 0.9;
    speechSynthesis.cancel(); speechSynthesis.speak(u);
  }
  document.addEventListener('click', function(e){
    var s = e.target.closest('[data-say]');
    if(s){ say(s.dataset.say); return; }
    if(document.body.classList.contains('hide-th')){
      var t = e.target.closest('.vth, .vex .th, .vnote');
      if(t) t.classList.toggle('peek');
    }
  });
  var h = document.getElementById('hideth');
  if(h) h.addEventListener('click', function(){
    var on = document.body.classList.toggle('hide-th');
    h.textContent = on ? 'แสดงคำแปล' : 'ซ่อนคำแปล';
    h.setAttribute('aria-pressed', on);
    document.querySelectorAll('.peek').forEach(function(p){ p.classList.remove('peek'); });
  });

  function el(tag, cls, text){
    var n = document.createElement(tag);
    if(cls) n.className = cls;
    if(text) n.textContent = text;
    if(tag === 'button') n.type = 'button';
    return n;
  }
  function deck(host){
    var all = JSON.parse(host.querySelector('script').textContent).cards, queue, open, tries;
    var stat = el('p','fc-stat'), face = el('button','fc-face'), row = el('div','fc-row');
    var no = el('button','btn ghost','ยังไม่ได้'), yes = el('button','btn','จำได้แล้ว');
    var hear = el('button','btn ghost','🔊 ฟัง'), again = el('button','btn ghost','↻ เริ่มใหม่');
    [no, yes, hear, again].forEach(function(b){ row.appendChild(b); });
    stat.setAttribute('aria-live','polite');
    host.appendChild(stat); host.appendChild(face); host.appendChild(row);
    function start(){
      queue = all.slice(); tries = 0;
      for(var i = queue.length - 1; i > 0; i--){
        var j = Math.floor(Math.random() * (i + 1)), t = queue[i]; queue[i] = queue[j]; queue[j] = t;
      }
      open = false; draw();
    }
    function draw(){
      var c = queue[0], end = !c;
      stat.textContent = 'จำได้แล้ว ' + (all.length - queue.length) + ' / ' + all.length + ' คำ';
      face.textContent = '';
      no.disabled = yes.disabled = hear.disabled = face.disabled = end;
      if(end){
        face.appendChild(el('b','','ครบทุกคำแล้ว 🎉'));
        face.appendChild(el('small','','กด "ยังไม่ได้" ไป ' + tries + ' ครั้ง'));
        return;
      }
      face.appendChild(el('b','',c[0]));
      face.appendChild(el('small','fc-ipa',c[1] + '  ' + c[2]));
      if(open){
        face.appendChild(el('strong','',c[3]));
        face.appendChild(el('span','',c[4]));
        face.appendChild(el('small','',c[5]));
      } else face.appendChild(el('small','','กดเพื่อดูคำแปล'));
    }
    face.addEventListener('click', function(){ open = !open; draw(); });
    yes.addEventListener('click', function(){ queue.shift(); open = false; draw(); });
    no.addEventListener('click', function(){ tries++; queue.push(queue.shift()); open = false; draw(); });
    hear.addEventListener('click', function(){ if(queue[0]) say(queue[0][0]); });
    again.addEventListener('click', start);
    start();
  }
  document.querySelectorAll('[data-cards]').forEach(deck);
})();
