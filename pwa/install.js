(function () {
  var KEY = 'clic30-install-dismissed-v2';

  function isStandalone() {
    return (
      (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) ||
      window.navigator.standalone === true
    );
  }

  var ua = navigator.userAgent || '';
  var isIOS =
    /iphone|ipad|ipod/i.test(ua) ||
    (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  var isAndroid = /android/i.test(ua);
  var deferred = null;

  function wasDismissedRecently() {
    try {
      var last = parseInt(localStorage.getItem(KEY) || '0', 10);
      return !!(last && Date.now() - last < 3 * 24 * 3600 * 1000);
    } catch (e) {
      return false;
    }
  }

  function bind(el, fn) {
    var lastFire = 0;
    function handler(ev) {
      var now = Date.now();
      if (now - lastFire < 500) return;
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
      ? 'background:#0B3B8C;color:#fff;border:0;border-radius:10px;padding:11px 16px;font-weight:700;font-size:15px;cursor:pointer;touch-action:manipulation'
      : 'background:transparent;color:#475569;border:0;font-size:20px;cursor:pointer;padding:8px 10px;touch-action:manipulation';
    return b;
  }

  function showGuide() {
    if (document.getElementById('clic30-guide')) return;
    var wrap = document.createElement('div');
    wrap.id = 'clic30-guide';
    wrap.style.cssText =
      'position:fixed;left:0;top:0;right:0;bottom:0;z-index:2147483647;' +
      'background:rgba(15,23,42,.62);display:flex;align-items:flex-end;justify-content:center;' +
      'padding:16px;font:15px/1.45 system-ui,-apple-system,sans-serif';
    var card = document.createElement('div');
    card.style.cssText =
      'background:#fff;color:#0F172A;border:1.5px solid #CBD5E1;border-radius:20px;' +
      'padding:20px;max-width:520px;width:100%;box-sizing:border-box;margin-bottom:12px;' +
      'box-shadow:0 20px 50px rgba(0,0,0,.3)';

    var title = document.createElement('div');
    title.textContent = isIOS
      ? 'Installer Clic30 sur iPhone / iPad'
      : (isAndroid ? 'Installer Clic30 sur Android' : 'Installer Clic30');
    title.style.cssText = 'font-weight:800;font-size:18px;margin-bottom:10px;color:#0B3B8C';
    card.appendChild(title);

    var ol = document.createElement('ol');
    ol.style.cssText = 'margin:0 0 16px 20px;padding:0;color:#334155';
    var steps = isIOS
      ? [
          'Fermez ce message, puis touchez le bouton Partager de Safari (carré avec une flèche vers le haut, en bas de l’écran ou via le menu •••).',
          'Faites défiler la liste et touchez « Sur l’écran d’accueil ».',
          'Touchez « Ajouter » en haut à droite.'
        ]
      : [
          'Ouvrez le menu de votre navigateur (icône ⋮ en haut à droite sur Chrome / Edge / Samsung Internet).',
          'Touchez « Installer l’application » ou « Ajouter à l’écran d’accueil ».',
          'Validez avec « Installer » ou « Ajouter ».'
        ];
    steps.forEach(function (t) {
      var li = document.createElement('li');
      li.textContent = t;
      li.style.marginBottom = '8px';
      ol.appendChild(li);
    });
    card.appendChild(ol);

    var row = document.createElement('div');
    row.style.cssText = 'display:flex;gap:10px;justify-content:flex-end;align-items:center';
    var ok = btn('Compris', true);
    bind(ok, function () {
      var g = document.getElementById('clic30-guide');
      if (g) g.remove();
    });
    row.appendChild(ok);
    card.appendChild(row);
    wrap.appendChild(card);
    bind(wrap, function (ev) {
      if (ev.target === wrap) wrap.remove();
    });
    document.body.appendChild(wrap);
  }

  function showBar(text, label, onClick) {
    if (isStandalone() || document.getElementById('clic30-install') || !document.body) return;
    var bar = document.createElement('div');
    bar.id = 'clic30-install';
    bar.style.cssText =
      'position:fixed;left:12px;right:12px;bottom:76px;z-index:2147483646;' +
      'background:#ffffff;color:#0F172A;border:1.5px solid #0B3B8C;border-radius:16px;' +
      'padding:11px 13px;font:14px/1.35 system-ui,-apple-system,sans-serif;' +
      'box-shadow:0 8px 28px rgba(11,59,140,.22);display:flex;gap:10px;align-items:center;' +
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

  function openInstall() {
    if (isStandalone()) return;
    if (deferred) {
      deferred.prompt();
      deferred.userChoice.then(function () {
        deferred = null;
        removeAll();
      });
      return;
    }
    showGuide();
  }

  // Expose API so the Flutter "Installer l'app" button works on both iPhone & Android.
  window.clic30IsStandalone = isStandalone;
  window.clic30OpenInstall = openInstall;

  window.addEventListener('beforeinstallprompt', function (e) {
    e.preventDefault();
    deferred = e;
    if (isStandalone() || wasDismissedRecently()) return;
    showBar(
      'Installez Clic30 sur votre écran d’accueil.',
      'Installer',
      openInstall
    );
  });

  window.addEventListener('appinstalled', removeAll);

  // Auto-suggest install softly after load on mobile (even if beforeinstallprompt didn't fire).
  window.addEventListener('load', function () {
    if (isStandalone() || wasDismissedRecently()) return;
    setTimeout(function () {
      if (document.getElementById('clic30-install') || isStandalone()) return;
      if (isIOS) {
        showBar('Installez Clic30 sur votre iPhone.', 'Installer', showGuide);
      } else if (isAndroid && !deferred) {
        showBar('Installez Clic30 sur votre téléphone.', 'Installer', openInstall);
      }
    }, 2800);
  });
})();
