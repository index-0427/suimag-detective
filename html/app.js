// 証拠ボード：カードの配置と線を描き、推理を提出する
(() => {
  const resource = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'suimag-detective';
  const TYPE_LABEL = { person: '人物', place: '場所', item: '物品', note: 'メモ', time: '時刻' };
  const LINK_LABELS = ['持っていた', 'そこにいた', '知り合い', '裏付け', '矛盾', 'その他'];

  const el = (id) => document.getElementById(id);
  const app = el('app');
  const canvas = el('canvas');
  const svg = el('links');

  let data = null;
  let positions = {};
  let links = [];
  let linkFrom = null;
  let pendingLink = null;
  let timerHandle = null;
  let deadline = 0;
  let saveHandle = null;

  const post = (name, body) =>
    fetch(`https://${resource}/${name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(body || {}),
    }).catch(() => {});

  const boardState = () => ({ positions, links });

  const scheduleSave = () => {
    clearTimeout(saveHandle);
    saveHandle = setTimeout(() => post('save', { board: boardState() }), 1000);
  };

  const defaultPosition = (index) => {
    const cols = Math.max(1, Math.floor((canvas.clientWidth - 40) / 220));
    return { x: 24 + (index % cols) * 220, y: 24 + Math.floor(index / cols) * 150 };
  };

  function renderCards() {
    canvas.querySelectorAll('.card').forEach((n) => n.remove());
    data.cards.forEach((card, index) => {
      if (!positions[card.id]) positions[card.id] = defaultPosition(index);
      const node = document.createElement('div');
      node.className = 'card';
      node.dataset.id = card.id;
      node.dataset.type = card.type;
      node.style.left = `${positions[card.id].x}px`;
      node.style.top = `${positions[card.id].y}px`;

      const type = document.createElement('div');
      type.className = 'type';
      type.textContent = TYPE_LABEL[card.type] || card.type;
      const title = document.createElement('div');
      title.className = 'title';
      title.textContent = card.title;
      const text = document.createElement('div');
      text.className = 'text';
      text.textContent = card.text || '';
      const btn = document.createElement('button');
      btn.className = 'link-btn';
      btn.textContent = 'つなぐ';
      btn.addEventListener('mousedown', (e) => e.stopPropagation());
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        startOrFinishLink(card.id);
      });

      node.append(type, title, text, btn);
      node.addEventListener('mousedown', (e) => startDrag(e, node, card.id));
      node.addEventListener('click', () => {
        if (linkFrom && linkFrom !== card.id) startOrFinishLink(card.id);
      });
      canvas.appendChild(node);
    });
    markSelected();
  }

  function cardCenter(id) {
    const node = canvas.querySelector(`.card[data-id="${CSS.escape(id)}"]`);
    if (!node) return null;
    return { x: node.offsetLeft + node.offsetWidth / 2, y: node.offsetTop + node.offsetHeight / 2 };
  }

  function renderLinks() {
    svg.innerHTML = '';
    links.forEach((link, i) => {
      const a = cardCenter(link.a);
      const b = cardCenter(link.b);
      if (!a || !b) return;
      const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
      line.setAttribute('x1', a.x);
      line.setAttribute('y1', a.y);
      line.setAttribute('x2', b.x);
      line.setAttribute('y2', b.y);
      line.addEventListener('click', () => {
        links.splice(i, 1);
        renderLinks();
        scheduleSave();
      });
      const label = document.createElementNS('http://www.w3.org/2000/svg', 'text');
      label.setAttribute('x', (a.x + b.x) / 2);
      label.setAttribute('y', (a.y + b.y) / 2 - 6);
      label.setAttribute('text-anchor', 'middle');
      label.textContent = link.label || '';
      svg.append(line, label);
    });
  }

  function markSelected() {
    canvas.querySelectorAll('.card').forEach((n) => n.classList.toggle('selected', n.dataset.id === linkFrom));
  }

  function startOrFinishLink(id) {
    if (!linkFrom) {
      linkFrom = id;
      markSelected();
      return;
    }
    if (linkFrom === id) {
      linkFrom = null;
      markSelected();
      return;
    }
    pendingLink = { a: linkFrom, b: id };
    linkFrom = null;
    markSelected();
    showPicker();
  }

  function showPicker() {
    const box = el('link-options');
    box.innerHTML = '';
    LINK_LABELS.forEach((label) => {
      const btn = document.createElement('button');
      btn.textContent = label;
      btn.addEventListener('click', () => {
        links.push({ ...pendingLink, label });
        pendingLink = null;
        el('link-picker').classList.add('hidden');
        renderLinks();
        scheduleSave();
      });
      box.appendChild(btn);
    });
    el('link-picker').classList.remove('hidden');
  }

  el('link-cancel').addEventListener('click', () => {
    pendingLink = null;
    el('link-picker').classList.add('hidden');
  });

  function startDrag(e, node, id) {
    if (e.button !== 0) return;
    const startX = e.clientX;
    const startY = e.clientY;
    const origin = { ...positions[id] };
    let moved = false;
    node.classList.add('dragging');

    const onMove = (ev) => {
      const dx = ev.clientX - startX;
      const dy = ev.clientY - startY;
      if (Math.abs(dx) + Math.abs(dy) > 3) moved = true;
      const x = Math.max(0, Math.min(canvas.clientWidth - node.offsetWidth, origin.x + dx));
      const y = Math.max(0, Math.min(canvas.clientHeight - node.offsetHeight, origin.y + dy));
      positions[id] = { x, y };
      node.style.left = `${x}px`;
      node.style.top = `${y}px`;
      renderLinks();
    };
    const onUp = () => {
      node.classList.remove('dragging');
      document.removeEventListener('mousemove', onMove);
      document.removeEventListener('mouseup', onUp);
      if (moved) scheduleSave();
    };
    document.addEventListener('mousemove', onMove);
    document.addEventListener('mouseup', onUp);
  }

  function renderForm() {
    const form = el('submit-form');
    const previous = {};
    form.querySelectorAll('select').forEach((s) => (previous[s.name] = s.value));
    form.innerHTML = '';
    data.questions.forEach((q) => {
      const label = document.createElement('label');
      label.textContent = q.label;
      const select = document.createElement('select');
      select.name = q.id;
      const blank = document.createElement('option');
      blank.value = '';
      blank.textContent = '選んでください';
      select.appendChild(blank);
      q.options.forEach((o) => {
        const opt = document.createElement('option');
        opt.value = o.id;
        opt.textContent = o.label;
        select.appendChild(opt);
      });
      if (previous[q.id]) select.value = previous[q.id];
      form.append(label, select);
    });
  }

  function renderTimer() {
    const left = Math.max(0, Math.round((deadline - Date.now()) / 1000));
    const m = Math.floor(left / 60);
    const s = String(left % 60).padStart(2, '0');
    el('timer').textContent = `残り ${m}:${s}`;
  }

  function render(next, fresh) {
    data = next;
    if (fresh) {
      positions = { ...((next.board && next.board.positions) || {}) };
      links = [...((next.board && next.board.links) || [])];
    }
    el('title').textContent = data.title;
    el('summary').textContent = data.summary;
    deadline = Date.now() + (data.secondsLeft || 0) * 1000;
    renderTimer();
    renderCards();
    renderLinks();
    renderForm();
  }

  function open(next) {
    app.classList.remove('hidden');
    render(next, true);
    clearInterval(timerHandle);
    timerHandle = setInterval(renderTimer, 1000);
  }

  function close(notify) {
    app.classList.add('hidden');
    clearInterval(timerHandle);
    clearTimeout(saveHandle);
    el('link-picker').classList.add('hidden');
    linkFrom = null;
    if (notify) post('close', { board: boardState() });
  }

  el('close').addEventListener('click', () => close(true));
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && !app.classList.contains('hidden')) close(true);
  });

  el('submit').addEventListener('click', () => {
    const answers = {};
    let missing = false;
    el('submit-form').querySelectorAll('select').forEach((s) => {
      if (!s.value) missing = true;
      answers[s.name] = s.value;
    });
    if (missing) {
      el('submit').textContent = 'すべて選んでください';
      setTimeout(() => (el('submit').textContent = '提出する'), 1500);
      return;
    }
    post('submit', { answers, board: boardState() });
  });

  window.addEventListener('message', (event) => {
    const msg = event.data || {};
    if (msg.action === 'open') open(msg.data);
    else if (msg.action === 'refresh' && data) render(msg.data, false);
    else if (msg.action === 'close') close(false);
  });
})();
