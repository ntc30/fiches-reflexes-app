(function () {
  var KEY = 'clic30-install-dismissed';
  var standalone =
    (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) ||
    window.navigator.standalone === true;
  if (standalone) return;

  try {
    var last = parseInt(localStorage.getItem(KEY) || '0', 10);
    if (last && Date.now() - last < 7 * 24 * 3600 * 1000) return;
  } catch (e) {}

  var ua = navigator.userAgent || '';
  var isIOS =
    /iphone|ipad|ipod/i.test(ua) ||
    (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  var deferred = null;

  function bind(el, fn) {
    var lastFire = 0;
    function handler(ev) {
      var now = Date.now();
      if (now - lastFire < 600) return;
      lastFire = now;
      if (ev && ev.stopPropagation) ev.stopPropagation();
      fn(ev);
    }
    el.addEventListener('pointerup', handler, true);
    el.addEventListener('touchend', handler, true);
    el.addEventListener('click', handler, true);
  }

  function removeAll() {
    ['clic30-install', 'clic30-guide'].forEach(function (id) {
      var n = document.getElementById(id);
      if (n) n.remove();
    });
  }

  function dismiss() {
    try { localStorage.setItem(KEY, String(Date.now())); } catch (e) {}
    removeAll();
  }

  function btn(label, primary) {
    var b = document.createElement('button');
    b.type = 'button';
    b.textContent = label;
    b.style.cssText = primary
      ? 'background:#4DA3FF;color:#0B1F4B;border:0;border-radius:10px;padding:12px 18px;font-weight:700;font-size:16px;cursor:pointer;touch-action:manipulation'
      : 'background:transparent;color:#fff;border:0;font-size:22px;cursor:pointer;padding:10px 12px;touch-action:manipulation';
    return b;
  }

  function showGuide() {
    if (document.getElementById('clic30-guide')) return;
    var wrap = document.createElement('div');
    wrap.id = 'clic30-guide';
    wrap.style.cssText =
      'position:fixed;left:0;top:0;right:0;bottom:0;z-index:2147483647;' +
      'background:rgba(0,0,0,.65);display:flex;align-items:flex-end;justify-content:center;' +
      'padding:16px;font:16px/1.45 system-ui,-apple-system,sans-serif';
    var card = document.createElement('div');
    card.style.cssText =
      'background:#0B1F4B;color:#fff;border:1.5px solid #4DA3FF;border-radius:18px;' +
      'padding:18px;max-width:520px;width:100%;box-sizing:border-box;margin-bottom:12px';
    var title = document.createElement('div');
    title.textContent = 'Installer Clic30 sur l’iPhone';
    title.style.cssText = 'font-weight:700;font-size:18px;margin-bottom:10px';
    card.appendChild(title);
    var ol = document.createElement('ol');
    ol.style.cssText = 'margin:0 0 14px 20px;padding:0';
    [
      'Dans Safari, touchez le bouton Partager (carré avec une flèche vers le haut, ou menu •••).',
      'Faites défiler la liste et touchez « Sur l’écran d’accueil ».',
      'Touchez « Ajouter ».'
    ].forEach(function (t) {
      var li = document.createElement('li');
      li.textContent = t;
      li.style.marginBottom = '6px';
      ol.appendChild(li);
    });
    card.appendChild(ol);
    var row = document.createElement('div');
    row.style.cssText = 'display:flex;gap:10px;justify-content:flex-end;align-items:center';
    if (typeof navigator.share === 'function') {
      var sh = btn('Ouvrir Partager', true);
      bind(sh, function () {
        try {
          var p = navigator.share({ title: 'Clic30', url: location.href });
          if (p && p.catch) p.catch(function () {});
        } catch (e) {}
      });
      row.appendChild(sh);
    }
    var ok = btn('Fermer', false);
    ok.style.fontSize = '16px';
    bind(ok, function () {
      var g = document.getElementById('clic30-guide');
      if (g) g.remove();
    });
    row.appendChild(ok);
    card.appendChild(row);
    wrap.appendChild(card);
    document.body.appendChild(wrap);
  }

  function show(text, label, onClick) {
    if (document.getElementById('clic30-install') || !document.body) return;
    var bar = document.createElement('div');
    bar.id = 'clic30-install';
    bar.style.cssText =
      'position:fixed;left:12px;right:12px;bottom:12px;z-index:2147483646;' +
      'background:#0B1F4B;color:#fff;border:1.5px solid #4DA3FF;border-radius:16px;' +
      'padding:12px 14px;font:14px/1.35 system-ui,-apple-system,sans-serif;' +
      'box-shadow:0 6px 24px rgba(0,0,0,.45);display:flex;gap:10px;align-items:center;' +
      'max-width:520px;margin:0 auto;pointer-events:auto;touch-action:manipulation';

    var msg = document.createElement('div');
    msg.style.flex = '1';
    msg.textContent = text;
    bar.appendChild(msg);

    if (label) {
      var ok = btn(label, true);
      bind(ok, onClick);
      bar.appendChild(ok);
    }

    var close = btn('✕', false);
    close.setAttribute('aria-label', 'Fermer');
    bind(close, dismiss);
    bar.appendChild(close);

    document.body.appendChild(bar);
  }

  window.addEventListener('beforeinstallprompt', function (e) {
    e.preventDefault();
    deferred = e;
    show('Installez Clic30 sur votre écran d’accueil pour y accéder en un clic.', 'Installer', function () {
      if (!deferred) return;
      deferred.prompt();
      deferred.userChoice.then(function () {
        deferred = null;
        removeAll();
      });
    });
  });

  window.addEventListener('appinstalled', removeAll);

  if (isIOS) {
    window.addEventListener('load', function () {
      setTimeout(function () {
        show('Installez Clic30 sur votre iPhone.', 'Comment faire ?', showGuide);
      }, 2500);
    });
  }
})();
