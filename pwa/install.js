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

  function dismiss() {
    try { localStorage.setItem(KEY, String(Date.now())); } catch (e) {}
    var bar = document.getElementById('clic30-install');
    if (bar) bar.remove();
  }

  function show(text, label, onClick) {
    if (document.getElementById('clic30-install') || !document.body) return;
    var bar = document.createElement('div');
    bar.id = 'clic30-install';
    bar.style.cssText =
      'position:fixed;left:12px;right:12px;bottom:12px;z-index:99999;' +
      'background:#0B1F4B;color:#fff;border:1.5px solid #4DA3FF;border-radius:16px;' +
      'padding:12px 14px;font:14px/1.35 system-ui,-apple-system,sans-serif;' +
      'box-shadow:0 6px 24px rgba(0,0,0,.45);display:flex;gap:10px;align-items:center;' +
      'max-width:520px;margin:0 auto';

    var msg = document.createElement('div');
    msg.style.flex = '1';
    msg.textContent = text;
    bar.appendChild(msg);

    if (label) {
      var ok = document.createElement('button');
      ok.textContent = label;
      ok.style.cssText =
        'background:#4DA3FF;color:#0B1F4B;border:0;border-radius:10px;' +
        'padding:8px 14px;font-weight:700;font-size:14px;cursor:pointer';
      ok.onclick = onClick;
      bar.appendChild(ok);
    }

    var close = document.createElement('button');
    close.textContent = '✕';
    close.setAttribute('aria-label', 'Fermer');
    close.style.cssText =
      'background:transparent;color:#fff;border:0;font-size:18px;cursor:pointer;padding:4px 6px';
    close.onclick = dismiss;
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
        var bar = document.getElementById('clic30-install');
        if (bar) bar.remove();
      });
    });
  });

  window.addEventListener('appinstalled', function () {
    var bar = document.getElementById('clic30-install');
    if (bar) bar.remove();
  });

  if (isIOS) {
    window.addEventListener('load', function () {
      setTimeout(function () {
        show('Installez Clic30 : appuyez sur Partager (carré avec une flèche), puis sur « Sur l’écran d’accueil ».', null, null);
      }, 2500);
    });
  }
})();
