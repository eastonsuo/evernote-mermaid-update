(function () {
  var TAG = '[mermaid-patch]';
  var lastDiag = '';

  function ensureBadge() {
    var id = '__mermaid_patch_badge__';
    var el = document.getElementById(id);
    if (el) return el;
    el = document.createElement('div');
    el.id = id;
    el.style.cssText =
      'position:fixed;right:6px;bottom:6px;z-index:2147483647;' +
      'font:11px/1.4 -apple-system,monospace;padding:3px 7px;' +
      'border-radius:3px;color:#fff;opacity:.9;cursor:pointer;' +
      'max-width:260px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;';
    el.title = 'click for diagnostics';
    el.addEventListener('click', showDiag);
    (document.body || document.documentElement).appendChild(el);
    return el;
  }

  function badge(text, color) {
    var el = ensureBadge();
    el.style.background = color || '#444';
    el.textContent = text;
  }

  function showDiag() {
    var id = '__mermaid_patch_diag__';
    var el = document.getElementById(id);
    if (el) { el.remove(); return; }
    el = document.createElement('pre');
    el.id = id;
    el.style.cssText =
      'position:fixed;right:6px;bottom:32px;z-index:2147483647;' +
      'max-width:520px;max-height:60vh;overflow:auto;' +
      'background:#111;color:#0f0;font:11px/1.5 monospace;' +
      'padding:8px 10px;border-radius:4px;white-space:pre-wrap;' +
      'box-shadow:0 4px 16px rgba(0,0,0,.4);';
    el.textContent = collectDiag();
    el.addEventListener('click', function () { el.remove(); });
    document.body.appendChild(el);
  }

  function safe(fn) { try { return fn(); } catch (e) { return '<<' + (e.message || e) + '>>'; } }

  function describe(v) {
    if (v === undefined) return 'undefined';
    if (v === null) return 'null';
    var t = typeof v;
    if (t === 'function') return 'function ' + (v.name || '(anon)');
    if (t === 'object') {
      var ctor = safe(function () { return Object.getPrototypeOf(v).constructor.name; });
      return 'object<' + ctor + '>';
    }
    return t + ' ' + JSON.stringify(v).slice(0, 40);
  }

  function listKeys(obj, max) {
    if (!obj) return '(none)';
    var ks = safe(function () { return Object.getOwnPropertyNames(obj); });
    if (typeof ks === 'string') return ks;
    return ks.slice(0, max || 40).join(', ') + (ks.length > (max || 40) ? ', …(' + ks.length + ' total)' : '');
  }

  function collectDiag() {
    var out = [];
    out.push('mermaid-patch diagnostics @ ' + new Date().toISOString());
    out.push('');
    out.push('window.mermaid: ' + describe(window.mermaid) +
      (window.mermaid ? ' (v' + window.mermaid.version + ')' : ''));
    out.push('window.EN     : ' + describe(window.EN));
    if (window.EN) {
      out.push('  ctor        : ' + describe(window.EN.constructor));
      out.push('  ctor keys   : ' + listKeys(window.EN.constructor));
      out.push('  inst keys   : ' + listKeys(window.EN, 25));
      out.push('  ctor.codeBlockManager : ' + describe(safe(function(){return window.EN.constructor.codeBlockManager;})));
      out.push('  inst.codeBlockManager : ' + describe(safe(function(){return window.EN.codeBlockManager;})));
      var inner = window.EN.editor;
      out.push('  .editor     : ' + describe(inner));
      if (inner) {
        out.push('    editor.ctor       : ' + describe(inner.constructor));
        out.push('    editor.ctor keys  : ' + listKeys(inner.constructor));
        out.push('    editor.ctor.codeBlockManager : ' + describe(safe(function(){return inner.constructor.codeBlockManager;})));
        out.push('    editor.codeBlockManager      : ' + describe(safe(function(){return inner.codeBlockManager;})));
      }
    }
    out.push('');
    out.push('-- scan window for {function with .codeBlockManager} --');
    var hits = 0;
    try {
      for (var k in window) {
        try {
          var v = window[k];
          if (typeof v === 'function' && v.codeBlockManager && typeof v.codeBlockManager.setReplacer === 'function') {
            out.push('  window.' + k + ' has .codeBlockManager (setReplacer ✓)');
            hits++;
          }
        } catch (_) {}
      }
    } catch (e) { out.push('scan err: ' + e); }
    if (!hits) out.push('  (none)');
    out.push('');
    out.push('-- scan window for objects with .setReplacer --');
    hits = 0;
    try {
      for (var k2 in window) {
        try {
          var v2 = window[k2];
          if (v2 && typeof v2 === 'object' && typeof v2.setReplacer === 'function') {
            out.push('  window.' + k2 + '.setReplacer ✓');
            hits++;
          }
        } catch (_) {}
      }
    } catch (e) { out.push('scan err: ' + e); }
    if (!hits) out.push('  (none)');
    out.push('');
    out.push('-- last status --');
    out.push(lastDiag || '(none)');
    return out.join('\n');
  }

  function getTheme() {
    var meta = document.querySelector('meta[name="dark-mode"]');
    return meta && meta.content === 'true' ? 'dark' : 'default';
  }

  function makeReplacer() {
    return function (source) {
      var wrapId = 'mp_' + Math.random().toString(36).slice(2, 12);
      var svgId  = 'mpsvg_' + Math.random().toString(36).slice(2, 12);
      setTimeout(function () {
        var host = document.getElementById(wrapId);
        if (!host) return;
        var fail = function (err) {
          host.innerHTML = '<pre style="color:#c00;white-space:pre-wrap;margin:0;font:12px/1.4 monospace;">'
            + 'mermaid v' + (window.mermaid && window.mermaid.version || '?') + ': '
            + String(err && err.message || err) + '</pre>';
        };
        try {
          var p = window.mermaid.render(svgId, source);
          if (p && typeof p.then === 'function') {
            p.then(function (res) {
              host.innerHTML = res.svg;
              if (res.bindFunctions) { try { res.bindFunctions(host); } catch (_) {} }
            }).catch(fail);
          } else {
            host.innerHTML = p;
          }
        } catch (err) { fail(err); }
      }, 0);
      return '<div id="' + wrapId + '" class="mermaid-host"></div>';
    };
  }

  function findCodeBlockManagers() {
    var found = [];
    function add(obj, label) {
      if (obj && typeof obj.setReplacer === 'function' && found.indexOf(obj) < 0) {
        obj.__cbmLabel = obj.__cbmLabel || label;
        found.push(obj);
      }
    }
    // Evernote wraps the real editor inside window.EN.editor
    var inner = window.EN && window.EN.editor;
    try { add(inner && inner.constructor && inner.constructor.codeBlockManager, 'EN.editor.ctor'); } catch (_) {}
    try { add(inner && inner.codeBlockManager, 'EN.editor.inst'); } catch (_) {}
    // Original guesses, kept as fallback
    try { add(window.EN && window.EN.constructor && window.EN.constructor.codeBlockManager, 'EN.ctor'); } catch (_) {}
    try { add(window.EN && window.EN.codeBlockManager, 'EN.inst'); } catch (_) {}
    // Shallow walk over window.EN's own properties for anything looking like a codeBlockManager
    try {
      if (window.EN) {
        Object.getOwnPropertyNames(window.EN).forEach(function (k) {
          try {
            var v = window.EN[k];
            if (v && typeof v === 'object') {
              if (typeof v.setReplacer === 'function') add(v, 'EN.' + k);
              if (v.codeBlockManager) add(v.codeBlockManager, 'EN.' + k + '.codeBlockManager');
              if (v.constructor && v.constructor.codeBlockManager) add(v.constructor.codeBlockManager, 'EN.' + k + '.ctor.codeBlockManager');
            }
          } catch (_) {}
        });
      }
    } catch (_) {}
    // Last resort: global scan
    try {
      for (var k in window) {
        try {
          var v = window[k];
          if (v && typeof v === 'function' && v.codeBlockManager) add(v.codeBlockManager, 'win.' + k);
          else if (v && typeof v === 'object' && typeof v.setReplacer === 'function') add(v, 'win.' + k);
        } catch (_) {}
      }
    } catch (_) {}
    return found;
  }

  var patched = false;
  function tryInstall() {
    if (patched) return true;
    if (!window.mermaid) { lastDiag = 'no window.mermaid'; badge('waiting for mermaid lib', '#888'); return false; }
    var managers = findCodeBlockManagers();
    if (!managers.length) {
      lastDiag = 'no codeBlockManager found yet (window.EN=' + describe(window.EN) + ')';
      badge('waiting for codeBlockManager (click)', '#888');
      return false;
    }

    try {
      window.mermaid.initialize({ startOnLoad: false, securityLevel: 'loose', theme: getTheme() });
    } catch (e) {
      lastDiag = 'initialize threw: ' + (e.message || e);
      badge('mermaid.initialize threw', '#b00');
      return false;
    }

    var replacer = makeReplacer();
    managers.forEach(function (cbm) {
      if (cbm.__mermaidPatched) return;
      cbm.__mermaidPatched = true;
      var origSet = cbm.setReplacer.bind(cbm);
      cbm.setReplacer = function (lang, fn) {
        if (lang === 'mermaid') return origSet('mermaid', replacer);
        return origSet(lang, fn);
      };
      origSet('mermaid', replacer);
    });

    patched = true;
    lastDiag = 'installed on ' + managers.map(function(m){return m.__cbmLabel;}).join(', ');
    badge('mermaid v' + (window.mermaid.version || '?') + ' (' + managers.length + ' cbm)', '#2DBD60');
    return true;
  }

  var tries = 0;
  (function loop() {
    if (tryInstall()) return;
    if (++tries > 300) {
      badge('gave up after 15s (click)', '#b00');
      return;
    }
    setTimeout(loop, 50);
  })();
})();
