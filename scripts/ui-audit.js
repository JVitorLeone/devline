// devline ui-audit: read-only measurements of the rendered page.
// Paste the whole file as one expression into the browser's JavaScript tool. It returns a JSON-able
// object and changes nothing on the page (no clicks, no typing, no style changes).
//
// The result never has typed values, options of a list, row headers, or text and links of table cells:
// fields show up by id, name or placeholder, and the address comes without query or hash. Labels, buttons
// (also inside a cell), column headers and messages keep their text. A selection component without a role
// is not recognized. A screenshot and the page's accessibility tree still show the real data.
//
// Options: set window.__devlineOpts before running, e.g.
//   window.__devlineOpts = { root: '#main', frame: 'iframe.modal', tolerance: 2, scale: [4, 8, 12, 16, 24, 32] }
//   root       CSS selector of the area to audit (default: body)
//   frame      CSS selector of a same-origin iframe to audit instead of the top document
//   tolerance  px under which two edges count as aligned (default 2)
//   nearMiss   px up to which a different edge counts as "almost aligned" (default 6)
//   scale      allowed spacing values in px (empty = no scale check)
//   keyPattern regex source for untranslated resource keys shown as text
//   maxItems   cap for every list in the result (default 40)
(() => {
  const o = Object.assign({ root: 'body', frame: null, tolerance: 2, nearMiss: 6, scale: [], keyPattern: '^[A-Z][A-Z0-9]*(_[A-Z0-9]+){2,}$', maxItems: 40 },
    Object.fromEntries(Object.entries(window.__devlineOpts || {}).filter(([, v]) => v !== undefined && v !== null && v !== '')));
  let doc = document;
  if (o.frame) {
    const f = document.querySelector(o.frame);
    if (!f || !f.contentDocument) { return { error: 'frame not found or not same-origin: ' + o.frame }; }
    doc = f.contentDocument;
  }
  const win = doc.defaultView;
  const root = doc.querySelector(o.root) || doc.body;
  const cap = (a) => a.slice(0, o.maxItems);

  const visible = (el) => {
    const r = el.getBoundingClientRect();
    if (r.width < 1 || r.height < 1) return false;
    const s = win.getComputedStyle(el);
    return s.visibility !== 'hidden' && s.display !== 'none' && parseFloat(s.opacity || '1') > 0;
  };
  const box = (el) => { const r = el.getBoundingClientRect(); return { x: Math.round(r.left), y: Math.round(r.top), w: Math.round(r.width), h: Math.round(r.height) }; };
  // Private: the closest of these two groups is one that holds data (a label inside a cell is not private).
  const buttonInput = 'input[type=button], input[type=submit], input[type=reset]';
  const dataSel = 'input, select, textarea, [contenteditable]:not([contenteditable="false"]), [role=textbox], [role=combobox], [role=listbox], [aria-haspopup=listbox], '
    + 'td, [role=gridcell], [role=cell], th[scope=row], [role=rowheader], :is(td, th[scope=row], [role=gridcell], [role=cell], [role=rowheader]) a';
  const textSel = 'button, [role=button], label, legend, th, ' + buttonInput;
  const isPrivate = (el) => { const e = el.closest(dataSel + ', ' + textSel); return !!e && e.matches(dataSel) && !e.matches(buttonInput); };
  const publicText = (el) => {
    const w = doc.createTreeWalker(el, NodeFilter.SHOW_TEXT);
    let s = ''; let x;
    while ((x = w.nextNode())) { if (visible(x.parentElement) && !isPrivate(x.parentElement)) s += x.textContent; }
    return s;
  };
  const name = (el) => {
    let s = el.tagName.toLowerCase();
    if (el.id) s += '#' + el.id;
    else if (el.getAttribute('name')) s += '[name=' + el.getAttribute('name') + ']';
    else if (typeof el.className === 'string' && el.className.trim()) s += '.' + el.className.trim().split(/\s+/).slice(0, 2).join('.');
    let t = '';
    if (el.matches(buttonInput)) t = el.value;
    else if (el.matches('button, [role=button], a, label, legend, th') && !isPrivate(el)) t = publicText(el);
    t = (t || el.getAttribute('placeholder') || '').trim().replace(/\s+/g, ' ');
    if (t) s += ' "' + t.slice(0, 30) + '"';
    return s;
  };

  const controlSel = 'input:not([type=hidden]), select, textarea, button, [role=button], a.btn, .btn';
  const controls = Array.from(root.querySelectorAll(controlSel)).filter(visible);
  const fields = controls.filter((el) => /^(INPUT|SELECT|TEXTAREA)$/.test(el.tagName) && !/^(button|submit|reset|image|checkbox|radio)$/i.test(el.type || ''));
  const labels = Array.from(root.querySelectorAll('label')).filter(visible);

  // Alignment: left edges that almost coincide (likely misalignment).
  const lefts = {};
  fields.concat(labels).forEach((el) => { const x = Math.round(el.getBoundingClientRect().left); (lefts[x] = lefts[x] || []).push(el); });
  const xs = Object.keys(lefts).map(Number).sort((a, b) => a - b);
  const nearMissAlignment = [];
  for (let i = 1; i < xs.length; i++) {
    const d = xs[i] - xs[i - 1];
    if (d > o.tolerance && d <= o.nearMiss) {
      nearMissAlignment.push({ leftA: xs[i - 1], leftB: xs[i], diffPx: d, a: lefts[xs[i - 1]].slice(0, 3).map(name), b: lefts[xs[i]].slice(0, 3).map(name) });
    }
  }

  // Row heights and vertical gaps between consecutive field rows in the same column.
  // A field joins the first column whose left edge is within nearMiss px (so a misaligned field
  // still counts as part of its column for spacing).
  const columns = {};
  fields.forEach((el) => {
    const r = el.getBoundingClientRect();
    const key = Object.keys(columns).find((k) => Math.abs(Number(k) - r.left) <= o.nearMiss) || String(Math.round(r.left));
    (columns[key] = columns[key] || []).push(r);
  });
  const gaps = [];
  Object.keys(columns).forEach((k) => {
    const rs = columns[k].sort((a, b) => a.top - b.top);
    for (let i = 1; i < rs.length; i++) { const g = Math.round(rs[i].top - rs[i - 1].bottom); if (g >= 0 && g < 200) gaps.push(g); }
  });
  const gapCounts = {};
  gaps.forEach((g) => { gapCounts[g] = (gapCounts[g] || 0) + 1; });
  const modeGap = Object.keys(gapCounts).sort((a, b) => gapCounts[b] - gapCounts[a])[0];
  const offScale = o.scale && o.scale.length ? Object.keys(gapCounts).map(Number).filter((g) => !o.scale.some((s) => Math.abs(s - g) <= o.tolerance)) : [];
  const heights = {};
  fields.forEach((el) => { const h = Math.round(el.getBoundingClientRect().height); heights[h] = (heights[h] || 0) + 1; });

  // Truncated or overflowing text.
  const truncated = [];
  Array.from(root.querySelectorAll('*')).forEach((el) => {
    if (truncated.length >= o.maxItems || !el.firstChild || !visible(el)) return;
    const hasText = Array.from(el.childNodes).some((n) => n.nodeType === 3 && n.textContent.trim());
    if (!hasText) return;
    if (el.scrollWidth > el.clientWidth + 1 && el.clientWidth > 0) {
      const s = win.getComputedStyle(el);
      if (s.overflowX !== 'visible' || s.textOverflow === 'ellipsis' || s.whiteSpace === 'nowrap') truncated.push({ el: name(el), box: box(el), scrollWidth: el.scrollWidth, clientWidth: el.clientWidth });
    }
  });

  // Overlapping controls.
  const overlaps = [];
  for (let i = 0; i < controls.length && overlaps.length < o.maxItems; i++) {
    const a = controls[i].getBoundingClientRect();
    for (let j = i + 1; j < controls.length; j++) {
      if (controls[i].contains(controls[j]) || controls[j].contains(controls[i])) continue;
      const b = controls[j].getBoundingClientRect();
      const w = Math.min(a.right, b.right) - Math.max(a.left, b.left);
      const h = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top);
      if (w > 2 && h > 2) overlaps.push({ a: name(controls[i]), b: name(controls[j]), overlapPx: [Math.round(w), Math.round(h)] });
    }
  }

  // Fields without an accessible label.
  const unlabeled = fields.filter((el) => {
    if (el.getAttribute('aria-label') || el.getAttribute('aria-labelledby') || el.closest('label')) return false;
    if (el.id && doc.querySelector('label[for="' + el.id.replace(/"/g, '\\"') + '"]')) return false;
    return true;
  }).map((el) => ({ el: name(el), placeholderOnly: !!el.getAttribute('placeholder') }));

  // Focus order vs visual order.
  const tabbables = controls.filter((el) => !el.disabled && el.tabIndex >= 0);
  const domOrder = tabbables.slice().sort((a, b) => {
    const ta = a.tabIndex > 0 ? a.tabIndex : Infinity; const tb = b.tabIndex > 0 ? b.tabIndex : Infinity;
    if (ta !== tb) return ta - tb;
    return a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING ? -1 : 1;
  });
  const focusInversions = [];
  for (let i = 1; i < domOrder.length && focusInversions.length < o.maxItems; i++) {
    const p = domOrder[i - 1].getBoundingClientRect(); const c = domOrder[i].getBoundingClientRect();
    if (c.top < p.top - 10 || (Math.abs(c.top - p.top) <= 10 && c.left < p.left - 10)) focusInversions.push({ from: name(domOrder[i - 1]), to: name(domOrder[i]) });
  }

  // Text contrast (WCAG ratio) against the first opaque background up the tree.
  const rgb = (s) => { const m = s.match(/rgba?\(([^)]+)\)/); if (!m) return null; const p = m[1].split(',').map((x) => parseFloat(x)); return { r: p[0], g: p[1], b: p[2], a: p.length > 3 ? p[3] : 1 }; };
  const lum = (c) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }; return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b); };
  const bgOf = (el) => { let e = el; while (e && e.nodeType === 1) { const c = rgb(win.getComputedStyle(e).backgroundColor); if (c && c.a > 0.9) return c; e = e.parentElement; } return { r: 255, g: 255, b: 255, a: 1 }; };
  const lowContrast = [];
  const textEls = Array.from(root.querySelectorAll('*')).filter((el) => visible(el) && Array.from(el.childNodes).some((n) => n.nodeType === 3 && n.textContent.trim()));
  const fontSizes = {};
  textEls.forEach((el) => {
    const s = win.getComputedStyle(el);
    const key = s.fontSize + ' ' + s.fontFamily.split(',')[0].replace(/["']/g, '');
    fontSizes[key] = (fontSizes[key] || 0) + 1;
    if (lowContrast.length >= o.maxItems) return;
    const fg = rgb(s.color); if (!fg) return;
    const L1 = lum(fg); const L2 = lum(bgOf(el));
    const ratio = (Math.max(L1, L2) + 0.05) / (Math.min(L1, L2) + 0.05);
    const large = parseFloat(s.fontSize) >= 24 || (parseFloat(s.fontSize) >= 18.66 && parseInt(s.fontWeight, 10) >= 700);
    if (ratio < (large ? 3 : 4.5)) lowContrast.push({ el: name(el), ratio: Math.round(ratio * 100) / 100, color: s.color });
  });

  // Visible texts and raw resource keys.
  const keyRx = new RegExp(o.keyPattern);
  const texts = []; const seen = {};
  const walker = doc.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  let n;
  while ((n = walker.nextNode())) {
    const t = n.textContent.trim().replace(/\s+/g, ' ');
    if (!t || seen[t] || !n.parentElement || !visible(n.parentElement)) continue;
    const tag = n.parentElement.tagName;
    if (tag === 'SCRIPT' || tag === 'STYLE' || isPrivate(n.parentElement)) continue;
    seen[t] = true; texts.push(t);
  }
  controls.forEach((el) => { const t = (el.getAttribute('placeholder') || (!isPrivate(el) && el.getAttribute('title')) || '').trim(); if (t && !seen[t]) { seen[t] = true; texts.push(t); } });
  const rawKeys = texts.filter((t) => keyRx.test(t));

  return {
    url: doc.location.origin + doc.location.pathname,
    viewport: { w: win.innerWidth, h: win.innerHeight, dpr: win.devicePixelRatio },
    counts: { controls: controls.length, fields: fields.length, labels: labels.length, texts: texts.length },
    nearMissAlignment: cap(nearMissAlignment),
    spacing: { verticalGaps: gapCounts, mostCommonGap: modeGap === undefined ? null : Number(modeGap), offScale: offScale, fieldHeights: heights },
    truncated: cap(truncated),
    overlaps: cap(overlaps),
    unlabeled: cap(unlabeled),
    focusInversions: cap(focusInversions),
    lowContrast: cap(lowContrast),
    fonts: fontSizes,
    rawKeys: cap(rawKeys),
    texts: texts.slice(0, 300)
  };
})()
