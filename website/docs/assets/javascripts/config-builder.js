/*
 * Back2Uo Config-Builder
 *
 * Builds a back2uomod.cfg in the browser. The data (all cvars, allowed values, texts and the cfg
 * as a template) is written into the page by website/hooks/cvars.py ("<!-- cvars builder -->"),
 * so the builder always matches the back2uomod.cfg of the branch the site was built from.
 * Nothing is sent anywhere; the values are only kept in the browser (localStorage).
 */
(function () {
  "use strict";

  var STORE_KEY = "b2u-config-builder-v1";

  var TEXT = {
    de: {
      search: "Cvar oder Text suchen …",
      onlyChanged: "Nur geänderte zeigen",
      presetRec: "Alles auf Empfehlung",
      presetRepo: "Werte der Repo-cfg",
      importFile: "cfg importieren …",
      importPaste: "cfg-Text einfügen",
      importApply: "Übernehmen",
      importPasteHint: "Inhalt einer vorhandenen back2uomod.cfg hier einfügen:",
      imported: "{n} Werte übernommen, {x} zusätzliche Zeilen in „Eigene Zeilen“.",
      changedCount: "{n} von {t} Werten weichen von der Empfehlung ab",
      reset: "Auf Empfehlung zurücksetzen",
      recommended: "Empfohlen",
      repo: "Repo-cfg",
      stock: "CoD2 1.3",
      override: "pro Modus/Map überschreibbar",
      outOfRange: "außerhalb {min} – {max}",
      notNumber: "keine Zahl",
      other: "anderer Wert …",
      extraTitle: "Eigene Zeilen (z. B. Werte pro Spielmodus oder Map)",
      extraHint: "Werden unverändert ans Ende der cfg gehängt. Beispiel:",
      extraHeader: "Eigene Zeilen (Config-Builder)",
      outTitle: "Ergebnis",
      outFull: "Komplette back2uomod.cfg",
      outDiff: "Nur Abweichungen von der Empfehlung",
      outComments: "Kommentare",
      langEn: "Englisch (Original)",
      langDe: "Deutsch",
      download: "back2uomod.cfg herunterladen",
      copy: "Kopieren",
      copied: "Kopiert",
      diffHeader: "Back2Uo: Abweichungen von den empfohlenen Werten (Config-Builder)",
      diffNone: "// Alle Werte entsprechen der Empfehlung.",
      confirmPreset: "Alle Werte überschreiben?",
    },
    en: {
      search: "Search cvar or text …",
      onlyChanged: "Show changed only",
      presetRec: "All recommended",
      presetRepo: "Values of the repo cfg",
      importFile: "Import cfg …",
      importPaste: "Paste cfg text",
      importApply: "Apply",
      importPasteHint: "Paste the content of an existing back2uomod.cfg here:",
      imported: "{n} values applied, {x} extra lines moved to “Custom lines”.",
      changedCount: "{n} of {t} values differ from the recommendation",
      reset: "Reset to recommended",
      recommended: "Recommended",
      repo: "Repo cfg",
      stock: "CoD2 1.3",
      override: "can be set per mode/map",
      outOfRange: "outside {min} – {max}",
      notNumber: "not a number",
      other: "other value …",
      extraTitle: "Custom lines (e.g. values per game mode or map)",
      extraHint: "Appended unchanged to the end of the cfg. Example:",
      extraHeader: "Custom lines (config builder)",
      outTitle: "Result",
      outFull: "Complete back2uomod.cfg",
      outDiff: "Only differences from the recommendation",
      outComments: "Comments",
      langEn: "English (original)",
      langDe: "German",
      download: "Download back2uomod.cfg",
      copy: "Copy",
      copied: "Copied",
      diffHeader: "Back2Uo: differences from the recommended values (config builder)",
      diffNone: "// All values match the recommendation.",
      confirmPreset: "Overwrite all values?",
    },
  };

  function fmt(s, args) {
    return s.replace(/\{(\w+)\}/g, function (_, k) { return args[k] !== undefined ? args[k] : ""; });
  }

  function el(tag, attrs, children) {
    var e = document.createElement(tag);
    if (attrs) {
      Object.keys(attrs).forEach(function (k) {
        if (k === "text") e.textContent = attrs[k];
        else if (k === "class") e.className = attrs[k];
        else if (k.slice(0, 2) === "on") e.addEventListener(k.slice(2), attrs[k]);
        else e.setAttribute(k, attrs[k]);
      });
    }
    (children || []).forEach(function (c) {
      if (c === null || c === undefined) return;
      e.appendChild(typeof c === "string" ? document.createTextNode(c) : c);
    });
    return e;
  }

  function clean(v) {
    return String(v === undefined || v === null ? "" : v).replace(/["\r\n]/g, "");
  }

  function init(root) {
    if (!root || root.dataset.ready) return;
    var dataEl = document.getElementById("b2u-builder-data");
    if (!dataEl) return;
    root.dataset.ready = "1";

    var data = JSON.parse(dataEl.textContent);
    var lang = TEXT[data.lang] ? data.lang : "en";
    var T = TEXT[lang];
    var cvars = data.cvars;
    var byName = {};
    cvars.forEach(function (c, i) { c.i = i; c.base = c.r !== null ? c.r : c.v; byName[c.n] = c; });

    // ---- state --------------------------------------------------------------------------------
    var state = { values: {}, extra: "", clang: data.tpl[lang] ? lang : "en", mode: "full" };
    try {
      var saved = JSON.parse(localStorage.getItem(STORE_KEY) || "null");
      if (saved) {
        Object.keys(saved.values || {}).forEach(function (n) { if (byName[n]) state.values[n] = clean(saved.values[n]); });
        state.extra = saved.extra || "";
        if (saved.clang && data.tpl[saved.clang]) state.clang = saved.clang;
        if (saved.mode === "diff" || saved.mode === "full") state.mode = saved.mode;
      }
    } catch (e) { /* ignore broken storage */ }

    function value(c) { return state.values.hasOwnProperty(c.n) ? state.values[c.n] : c.base; }
    function changed(c) { return value(c) !== c.base; }

    function save() {
      var values = {};
      cvars.forEach(function (c) { if (changed(c)) values[c.n] = value(c); });
      try {
        localStorage.setItem(STORE_KEY, JSON.stringify({ values: values, extra: state.extra, clang: state.clang, mode: state.mode }));
      } catch (e) { /* private mode */ }
    }

    // ---- toolbar ------------------------------------------------------------------------------
    var search = el("input", { type: "search", class: "md-input b2u-bld-search", placeholder: T.search });
    var onlyChanged = el("input", { type: "checkbox" });
    var status = el("span", { class: "b2u-bld-status" });
    var fileInput = el("input", { type: "file", accept: ".cfg,.txt,text/plain", hidden: "hidden" });
    var pasteBox = el("textarea", { class: "b2u-bld-paste", rows: "6", spellcheck: "false" });
    var pasteWrap = el("div", { class: "b2u-bld-pastewrap", hidden: "hidden" }, [
      el("p", { text: T.importPasteHint }), pasteBox,
      el("button", { type: "button", class: "md-button md-button--primary", text: T.importApply, onclick: function () {
        importCfg(pasteBox.value); pasteBox.value = ""; pasteWrap.hidden = true;
      } }),
    ]);
    var message = el("div", { class: "b2u-bld-message", hidden: "hidden" });

    function preset(fn) {
      if (Object.keys(state.values).length && !window.confirm(T.confirmPreset)) return;
      state.values = {};
      cvars.forEach(function (c) { var v = fn(c); if (v !== c.base) state.values[c.n] = v; });
      refreshAll();
    }

    var bar = el("div", { class: "b2u-bld-bar" }, [
      search,
      el("label", { class: "b2u-bld-check" }, [onlyChanged, " " + T.onlyChanged]),
      el("span", { class: "b2u-bld-buttons" }, [
        el("button", { type: "button", class: "md-button", text: T.presetRec, onclick: function () { preset(function (c) { return c.base; }); } }),
        el("button", { type: "button", class: "md-button", text: T.presetRepo, onclick: function () { preset(function (c) { return c.v; }); } }),
        el("button", { type: "button", class: "md-button", text: T.importFile, onclick: function () { fileInput.click(); } }),
        el("button", { type: "button", class: "md-button", text: T.importPaste, onclick: function () { pasteWrap.hidden = !pasteWrap.hidden; } }),
      ]),
      fileInput,
    ]);

    fileInput.addEventListener("change", function () {
      var f = fileInput.files && fileInput.files[0];
      if (!f) return;
      var reader = new FileReader();
      reader.onload = function () { importCfg(String(reader.result)); fileInput.value = ""; };
      reader.readAsText(f);
    });

    function importCfg(text) {
      var n = 0, extra = [];
      text.split(/\r?\n/).forEach(function (line) {
        var m = /^\s*set[as]?\s+(\S+)\s+(?:"([^"]*)"|(\S+))/i.exec(line);
        if (!m) return;
        var name = m[1], v = clean(m[2] !== undefined ? m[2] : m[3]);
        var c = byName[name];
        if (c) {
          if (v === c.base) delete state.values[name]; else state.values[name] = v;
          n++;
        } else if (/^back2uo_/i.test(name)) {
          extra.push(line.trim());
        }
      });
      var known = state.extra.split(/\r?\n/).map(function (l) { return l.trim(); });
      extra = extra.filter(function (l, i) { return known.indexOf(l) < 0 && extra.indexOf(l) === i; });
      if (extra.length) {
        state.extra = (state.extra.trim() ? state.extra.replace(/\s+$/, "") + "\n" : "") + extra.join("\n");
        extraBox.value = state.extra;
      }
      message.textContent = fmt(T.imported, { n: n, x: extra.length });
      message.hidden = false;
      refreshAll();
    }

    // ---- cvar rows ----------------------------------------------------------------------------
    var groups = el("div", { class: "b2u-bld-groups" });
    var rows = [];
    var sections = [];
    var curSec = null, curSub = null, subBox = null;

    cvars.forEach(function (c) {
      if (!curSec || curSec.name !== c.sec) {
        var body = el("div", { class: "b2u-bld-secbody" });
        var count = el("span", { class: "b2u-bld-seccount" });
        var det = el("details", { class: "b2u-bld-sec" }, [el("summary", {}, [c.sec, count]), body]);
        curSec = { name: c.sec, el: det, body: body, count: count, rows: [] };
        sections.push(curSec);
        groups.appendChild(det);
        curSub = null;
      }
      if (curSub !== c.sub) {
        curSub = c.sub;
        subBox = el("div", { class: "b2u-bld-sub" }, [el("h4", { text: c.sub })]);
        curSec.body.appendChild(subBox);
      }
      var row = buildRow(c);
      curSec.rows.push(row);
      rows.push(row);
      subBox.appendChild(row.el);
    });

    function buildRow(c) {
      var input, select = null;
      if (c.kind === "select") {
        select = el("select", { class: "b2u-bld-input" });
        c.opts.forEach(function (o) { select.appendChild(el("option", { value: o[0], text: o[0] + " = " + o[1] })); });
        select.appendChild(el("option", { value: "__other", text: T.other }));
        input = el("input", { type: "text", class: "b2u-bld-input b2u-bld-other", hidden: "hidden", spellcheck: "false" });
      } else {
        input = el("input", {
          type: "text",
          class: "b2u-bld-input" + (c.kind === "number" ? " b2u-bld-num" : " b2u-bld-text"),
          inputmode: c.kind === "number" ? "decimal" : "text",
          spellcheck: "false",
        });
        if (c.kind === "number" && c.opts && c.opts.length) {
          var listId = "b2u-dl-" + c.i;
          var dl = el("datalist", { id: listId });
          c.opts.forEach(function (o) { dl.appendChild(el("option", { value: o[0], label: o[1] })); });
          input.setAttribute("list", listId);
          input._datalist = dl;
        }
      }
      var warn = el("span", { class: "b2u-bld-warn" });
      var reset = el("button", { type: "button", class: "b2u-bld-reset", title: T.reset, "aria-label": T.reset, text: "↺" });

      var meta = [];
      if (c.vals) meta.push(c.vals);
      if (c.r !== null) meta.push(T.recommended + ": " + c.r);
      if (c.st) meta.push(T.stock + ": " + c.st);
      if (c.v !== c.base) meta.push(T.repo + ": \"" + c.v + "\"");
      if (c.ov) meta.push(T.override);
      (c.notes || []).forEach(function (n) { meta.push(n); });

      var label = el("div", { class: "b2u-bld-label" }, [
        el("code", { class: "b2u-cvar", text: c.n }),
        el("div", { class: "b2u-bld-desc", text: c.d || "" }),
        el("div", { class: "b2u-bld-meta", text: meta.join(" · ") }),
      ]);
      var control = el("div", { class: "b2u-bld-control" }, [select, input, input._datalist || null, reset, warn]);
      var rowEl = el("div", { class: "b2u-bld-row" }, [label, control]);
      var row = { c: c, el: rowEl, input: input, select: select, warn: warn, text: (c.n + " " + c.d + " " + c.sub + " " + c.sec + " " + (c.vals || "")).toLowerCase() };

      function set(v) {
        v = clean(v);
        if (v === c.base) delete state.values[c.n]; else state.values[c.n] = v;
        refreshRow(row);
        refreshSummary();
      }
      if (select) {
        select.addEventListener("change", function () {
          if (select.value === "__other") { input.hidden = false; input.value = value(c); input.focus(); return; }
          input.hidden = true;
          set(select.value);
        });
      }
      input.addEventListener("input", function () { set(input.value); });
      reset.addEventListener("click", function () { delete state.values[c.n]; refreshRow(row); refreshSummary(); });
      return row;
    }

    function refreshRow(row) {
      var c = row.c, v = value(c);
      if (row.select) {
        var known = c.opts.some(function (o) { return o[0] === v; });
        if (known) { row.select.value = v; row.input.hidden = true; }
        else { row.select.value = "__other"; row.input.hidden = false; if (document.activeElement !== row.input) row.input.value = v; }
      } else if (document.activeElement !== row.input) {
        row.input.value = v;
      }
      var warn = "";
      if (c.kind === "number" && v !== "") {
        var num = Number(v);
        if (isNaN(num)) warn = T.notNumber;
        else if ((c.min !== undefined && num < Number(c.min)) || (c.max !== undefined && num > Number(c.max))) {
          warn = fmt(T.outOfRange, { min: c.min !== undefined ? c.min : "", max: c.max !== undefined ? c.max : "" });
        }
      }
      row.warn.textContent = warn;
      row.el.classList.toggle("b2u-bld-changed", changed(c));
      row.el.classList.toggle("b2u-bld-invalid", !!warn);
    }

    // ---- custom lines -------------------------------------------------------------------------
    var extraBox = el("textarea", { class: "b2u-bld-extra", rows: "5", spellcheck: "false" });
    extraBox.value = state.extra;
    extraBox.addEventListener("input", function () { state.extra = extraBox.value; refreshSummary(); });
    var extraDet = el("details", { class: "b2u-bld-sec" }, [
      el("summary", { text: T.extraTitle }),
      el("div", { class: "b2u-bld-secbody" }, [
        el("p", {}, [T.extraHint + " ", el("code", { text: 'set back2uo_sprint_length_sd "1"' })]),
        extraBox,
      ]),
    ]);

    // ---- output -------------------------------------------------------------------------------
    var modeSel = el("select", { class: "b2u-bld-input" }, [
      el("option", { value: "full", text: T.outFull }),
      el("option", { value: "diff", text: T.outDiff }),
    ]);
    var clangSel = el("select", { class: "b2u-bld-input" });
    Object.keys(data.tpl).forEach(function (l) {
      clangSel.appendChild(el("option", { value: l, text: l === "de" ? T.langDe : T.langEn }));
    });
    modeSel.value = state.mode;
    clangSel.value = state.clang;
    modeSel.addEventListener("change", function () { state.mode = modeSel.value; refreshSummary(); });
    clangSel.addEventListener("change", function () { state.clang = clangSel.value; refreshSummary(); });

    var preview = el("textarea", { class: "b2u-bld-preview", rows: "18", readonly: "readonly", spellcheck: "false", wrap: "off" });
    var copyBtn = el("button", { type: "button", class: "md-button", text: T.copy });
    var dlBtn = el("button", { type: "button", class: "md-button md-button--primary", text: T.download });

    function setLine(c, col, comment) {
      var line = "set " + c.n + ' "' + value(c) + '"';
      if (!comment) return line;
      return line + " ".repeat(Math.max(col - line.length, 1)) + "// " + comment;
    }

    function extraLines() {
      var t = state.extra.replace(/\s+$/, "");
      if (!t) return [];
      var head = "// " + T.extraHeader + " //";
      var bar = "/".repeat(head.length);
      return ["", "", bar, head, bar, ""].concat(t.split(/\r?\n/));
    }

    function generate() {
      var out;
      if (state.mode === "diff") {
        out = ["// " + T.diffHeader, ""];
        var any = false;
        cvars.forEach(function (c) { if (changed(c)) { out.push(setLine(c, 0, "")); any = true; } });
        if (!any) out.push(T.diffNone);
      } else {
        out = data.tpl[state.clang].map(function (l) {
          return typeof l === "string" ? l : setLine(cvars[l[0]], l[1], l[2]);
        });
      }
      return out.concat(extraLines()).join("\n") + "\n";
    }

    copyBtn.addEventListener("click", function () {
      var text = generate();
      var done = function () {
        copyBtn.textContent = T.copied;
        setTimeout(function () { copyBtn.textContent = T.copy; }, 1500);
      };
      if (navigator.clipboard && window.isSecureContext) navigator.clipboard.writeText(text).then(done);
      else { preview.select(); document.execCommand("copy"); done(); }
    });
    dlBtn.addEventListener("click", function () {
      var blob = new Blob([generate().replace(/\n/g, "\r\n")], { type: "text/plain;charset=utf-8" });
      var a = el("a", { href: URL.createObjectURL(blob), download: "back2uomod.cfg" });
      document.body.appendChild(a);
      a.click();
      setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 0);
    });

    var output = el("div", { class: "b2u-bld-output" }, [
      el("h2", { id: "b2u-builder-result", text: T.outTitle }),
      el("div", { class: "b2u-bld-bar" }, [
        modeSel,
        el("label", { class: "b2u-bld-check" }, [T.outComments + " ", clangSel]),
        el("span", { class: "b2u-bld-buttons" }, [dlBtn, copyBtn]),
      ]),
      preview,
    ]);

    // ---- filter & refresh ---------------------------------------------------------------------
    function applyFilter() {
      var q = search.value.trim().toLowerCase();
      var only = onlyChanged.checked;
      sections.forEach(function (sec) {
        var visible = 0;
        sec.rows.forEach(function (row) {
          var show = (!q || row.text.indexOf(q) >= 0) && (!only || changed(row.c));
          row.el.hidden = !show;
          if (show) visible++;
        });
        Array.prototype.forEach.call(sec.body.querySelectorAll(".b2u-bld-sub"), function (sub) {
          sub.hidden = !sub.querySelector(".b2u-bld-row:not([hidden])");
        });
        sec.el.hidden = visible === 0;
        if (q || only) sec.el.open = visible > 0;
      });
    }

    function refreshSummary() {
      var n = 0;
      sections.forEach(function (sec) {
        var k = sec.rows.filter(function (r) { return changed(r.c); }).length;
        sec.count.textContent = k ? " · " + k : "";
        n += k;
      });
      status.textContent = fmt(T.changedCount, { n: n, t: cvars.length });
      preview.value = generate();
      save();
    }

    function refreshAll() {
      rows.forEach(refreshRow);
      applyFilter();
      refreshSummary();
    }

    search.addEventListener("input", applyFilter);
    onlyChanged.addEventListener("change", applyFilter);

    root.appendChild(bar);
    root.appendChild(pasteWrap);
    root.appendChild(message);
    root.appendChild(el("p", { class: "b2u-bld-statusline" }, [status]));
    root.appendChild(groups);
    root.appendChild(extraDet);
    root.appendChild(output);
    refreshAll();
  }

  function start() { init(document.getElementById("b2u-builder")); }
  if (window.document$ && typeof window.document$.subscribe === "function") window.document$.subscribe(start);
  else if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start);
  else start();
})();
