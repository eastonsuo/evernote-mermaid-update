(function () {
  // 印象笔记's markdown bundle renders [toc] entries as
  //     <a href="javascript:document.getElementById('nanoagent-...').scrollIntoView();">
  // Inside WKWebView, javascript: hrefs trigger a navigation event that the
  // host's WKNavigationDelegate hands off to NSWorkspace, which pops the
  // "No app set to open this URL" dialog. To make matters worse, the IDs
  // inside the href are URL-percent-encoded multiple times, so even if the
  // JS ran inline it would call getElementById() with a string that does
  // not match the actual DOM id.
  //
  // Fix: capture-phase click handler that
  //   1. cancels the navigation,
  //   2. extracts the id passed to getElementById(),
  //   3. peels off encoding layers until getElementById finds the element,
  //   4. scrolls it into view.

  var TARGET_RE = /document\.getElementById\(['"]([^'"]+)['"]\)\.scrollIntoView\(\)/;

  function findById(raw) {
    var id = raw;
    for (var i = 0; i < 5; i++) {
      var el = document.getElementById(id);
      if (el) return el;
      if (id.indexOf('%') < 0) break;
      try {
        var next = decodeURIComponent(id);
        if (next === id) break;
        id = next;
      } catch (_) { break; }
    }
    return null;
  }

  function onClick(e) {
    var a = e.target;
    while (a && a.tagName !== 'A') a = a.parentNode;
    if (!a) return;
    var href = a.getAttribute('href') || '';
    if (!/^\s*javascript:/i.test(href)) return;

    e.preventDefault();
    e.stopPropagation();

    var code = href.replace(/^\s*javascript:\s*/i, '');
    // Try multiple decoding levels on the WHOLE code string too, in case
    // the entire URL was over-encoded.
    var attempts = [code];
    var cur = code;
    for (var i = 0; i < 3; i++) {
      try {
        var next = decodeURIComponent(cur);
        if (next === cur) break;
        attempts.push(next);
        cur = next;
      } catch (_) { break; }
    }

    for (var j = 0; j < attempts.length; j++) {
      var m = attempts[j].match(TARGET_RE);
      if (m) {
        var el = findById(m[1]);
        if (el) {
          try { el.scrollIntoView({ behavior: 'smooth', block: 'start' }); }
          catch (_) { el.scrollIntoView(); }
          return;
        }
      }
    }

    // Last resort: try executing the code as-is (most-decoded form first).
    for (var k = attempts.length - 1; k >= 0; k--) {
      try { new Function(attempts[k])(); return; } catch (_) {}
    }
  }

  document.addEventListener('click', onClick, true);
})();
