enum HTMLTemplate {
    static let html: String = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <link rel="stylesheet" href="github-light.css" media="(prefers-color-scheme: light)">
    <link rel="stylesheet" href="github-dark.css" media="(prefers-color-scheme: dark)">
    <style>
    *, *::before, *::after { box-sizing: border-box; }

    :root { color-scheme: light dark; }

    html, body {
        margin: 0;
        padding: 0;
        height: 100%;
    }

    body {
        font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif;
        font-size: 15px;
        line-height: 1.7;
        color: #24292f;
        background: #ffffff;
        -webkit-font-smoothing: antialiased;
    }

    #content {
        max-width: 1560px;
        margin: 0 auto;
        padding: 28px 32px 80px;
    }

    h1, h2, h3, h4, h5, h6 {
        margin-top: 24px;
        margin-bottom: 16px;
        font-weight: 600;
        line-height: 1.25;
    }
    h1 { font-size: 2em;   padding-bottom: .3em; border-bottom: 1px solid #d1d9e0; }
    h2 { font-size: 1.5em; padding-bottom: .3em; border-bottom: 1px solid #d1d9e0; }
    h3 { font-size: 1.25em; }
    h4 { font-size: 1em; }

    p, ul, ol, blockquote, table, pre, details {
        margin-top: 0;
        margin-bottom: 16px;
    }
    a { color: #0969da; text-decoration: none; }
    a:hover { text-decoration: underline; }

    strong { font-weight: 600; }

    hr {
        height: 2px;
        padding: 0;
        margin: 24px 0;
        background-color: #d1d9e0;
        border: 0;
    }

    ul, ol { padding-left: 2em; }
    li + li { margin-top: .25em; }
    li > p { margin-top: 16px; }

    blockquote {
        margin-left: 0;
        padding: 0 1em;
        color: #59636e;
        border-left: 3px solid #d1d9e0;
    }

    code {
        font-family: "SF Mono", "Menlo", "Monaco", "Courier New", monospace;
        font-size: 0.9em;
        padding: 0.2em 0.4em;
        margin: 0;
        background-color: rgba(175, 184, 193, 0.2);
        border-radius: 4px;
    }

    pre {
        padding: 16px;
        overflow: auto;
        font-size: 0.88em;
        line-height: 1.5;
        background-color: #f6f8fa;
        border-radius: 6px;
    }

    pre code {
        padding: 0;
        margin: 0;
        background: transparent;
        border: 0;
        font-size: 100%;
    }

    table {
        border-spacing: 0;
        border-collapse: collapse;
        width: auto;
        max-width: 100%;
        overflow: auto;
    }
    th, td {
        padding: 6px 13px;
        border: 1px solid #d1d9e0;
    }
    th {
        font-weight: 600;
        background-color: #f6f8fa;
    }
    tr:nth-child(2n) { background-color: #f6f8fa; }

    img {
        max-width: 100%;
        height: auto;
        border-radius: 4px;
    }

    .task-list-item {
        list-style: none;
        margin-left: -1.5em;
    }
    .task-list-item input[type="checkbox"] {
        margin-right: 0.5em;
        vertical-align: middle;
    }

    .find-highlight {
        background-color: #fff3a8;
        border-radius: 2px;
        padding: 0 1px;
    }
    .find-highlight.find-current {
        background-color: #ff9632;
        color: #fff;
    }

    .mermaid-container {
        margin-bottom: 16px;
        border: 1px solid #d1d9e0;
        border-radius: 6px;
        background: #ffffff;
        overflow: hidden;
        position: relative;
    }
    .mermaid-container.mermaid-expanded {
        position: fixed;
        inset: 0;
        z-index: 1000;
        margin: 0;
        border: 0;
        border-radius: 0;
        display: flex;
        flex-direction: column;
    }
    .mermaid-toolbar {
        display: flex;
        align-items: center;
        justify-content: flex-end;
        gap: 4px;
        padding: 4px 8px;
        border-bottom: 1px solid #d1d9e0;
        background: #f6f8fa;
        flex-shrink: 0;
    }
    .mermaid-btn {
        appearance: none;
        border: 1px solid transparent;
        background: transparent;
        color: #59636e;
        font: inherit;
        font-size: 12px;
        line-height: 1;
        padding: 4px 7px;
        border-radius: 4px;
        cursor: pointer;
    }
    .mermaid-btn:hover {
        background: rgba(175, 184, 193, 0.25);
        color: #24292f;
    }
    .mermaid-btn:focus-visible {
        outline: 2px solid #0969da;
        outline-offset: 1px;
    }
    .mermaid-zoom-label {
        min-width: 40px;
        text-align: center;
        font-size: 12px;
        font-variant-numeric: tabular-nums;
        color: #59636e;
        user-select: none;
    }
    .mermaid-viewport {
        position: relative;
        display: flex;
        align-items: center;
        justify-content: center;
        overflow: hidden;
        min-height: 140px;
        max-height: 70vh;
        touch-action: none;
        cursor: grab;
        outline: none;
    }
    .mermaid-viewport:focus-visible {
        box-shadow: inset 0 0 0 2px #0969da;
    }
    .mermaid-viewport.is-dragging {
        cursor: grabbing;
    }
    .mermaid-container.mermaid-expanded .mermaid-viewport {
        flex: 1;
        min-height: 0;
        max-height: none;
    }
    .mermaid-stage {
        flex-shrink: 0;
        padding: 12px;
        transform-origin: center center;
        transition: transform 120ms ease-out;
    }
    .mermaid-viewport.is-dragging .mermaid-stage {
        transition: none;
    }
    .mermaid-error-message {
        margin: 0 0 8px;
        font-size: 13px;
        color: #cf222e;
    }
    .mermaid-container svg .sectionTitle,
    .mermaid-container svg .sectionTitle0,
    .mermaid-container svg .sectionTitle1,
    .mermaid-container svg .sectionTitle2,
    .mermaid-container svg .sectionTitle3 {
        fill: #24292f !important;
        font-weight: 600;
    }
    .mermaid-container svg .titleText {
        fill: #24292f !important;
        font-weight: 600;
    }
    .mermaid-container svg .grid .tick text {
        fill: #59636e !important;
    }
    .mermaid-container svg .activeText0,
    .mermaid-container svg .activeText1,
    .mermaid-container svg .activeText2,
    .mermaid-container svg .activeText3,
    .mermaid-container svg .critText0,
    .mermaid-container svg .critText1,
    .mermaid-container svg .critText2,
    .mermaid-container svg .critText3,
    .mermaid-container svg .activeCritText0,
    .mermaid-container svg .activeCritText1,
    .mermaid-container svg .activeCritText2,
    .mermaid-container svg .activeCritText3 {
        fill: #ffffff !important;
    }
    .mermaid-container svg .doneText0,
    .mermaid-container svg .doneText1,
    .mermaid-container svg .doneText2,
    .mermaid-container svg .doneText3 {
        fill: #24292f !important;
    }
    .mermaid-container svg .taskTextOutsideLeft,
    .mermaid-container svg .taskTextOutsideRight,
    .mermaid-container svg .taskTextOutside0,
    .mermaid-container svg .taskTextOutside1,
    .mermaid-container svg .taskTextOutside2,
    .mermaid-container svg .taskTextOutside3 {
        fill: #24292f !important;
    }
    pre.mermaid-error {
        border: 1px solid #cf222e;
    }

    #loading {
        display: flex;
        align-items: center;
        justify-content: center;
        height: 100vh;
        color: #59636e;
        font-size: 14px;
    }

    @media (prefers-color-scheme: dark) {
        body {
            color: #e6edf3;
            background: #0d1117;
        }
        a { color: #58a6ff; }
        h1, h2 { border-bottom-color: #30363d; }
        hr { background-color: #30363d; }
        blockquote { color: #8b949e; border-left-color: #30363d; }
        code { background-color: rgba(110, 118, 129, 0.3); }
        pre { background-color: #161b22; }
        th { background-color: #161b22; }
        th, td { border-color: #30363d; }
        tr:nth-child(2n) { background-color: #161b22; }
        #loading { color: #8b949e; }
        .find-highlight { background-color: #625a2e; color: #e6edf3; }
        .find-highlight.find-current { background-color: #c47616; color: #fff; }
        .mermaid-container { border-color: #30363d; background: #0d1117; }
        .mermaid-toolbar { border-bottom-color: #30363d; background: #161b22; }
        .mermaid-btn { color: #8b949e; }
        .mermaid-btn:hover { background: rgba(110, 118, 129, 0.3); color: #e6edf3; }
        .mermaid-zoom-label { color: #8b949e; }
        .mermaid-error-message { color: #f85149; }
        .mermaid-container svg .sectionTitle,
        .mermaid-container svg .sectionTitle0,
        .mermaid-container svg .sectionTitle1,
        .mermaid-container svg .sectionTitle2,
        .mermaid-container svg .sectionTitle3,
        .mermaid-container svg .titleText,
        .mermaid-container svg .doneText0,
        .mermaid-container svg .doneText1,
        .mermaid-container svg .doneText2,
        .mermaid-container svg .doneText3,
        .mermaid-container svg .taskTextOutsideLeft,
        .mermaid-container svg .taskTextOutsideRight,
        .mermaid-container svg .taskTextOutside0,
        .mermaid-container svg .taskTextOutside1,
        .mermaid-container svg .taskTextOutside2,
        .mermaid-container svg .taskTextOutside3 {
            fill: #e6edf3 !important;
        }
        .mermaid-container svg .grid .tick text {
            fill: #8b949e !important;
        }
        pre.mermaid-error { border-color: #f85149; }
    }
    </style>
    </head>
    <body>
    <div id="loading">Loading renderer…</div>
    <div id="content" style="display:none;"></div>

    <script src="marked.min.js"></script>
    <script src="highlight.min.js"></script>
    <script src="mermaid.min.js"></script>
    <script>
    (function() {
        marked.setOptions({ gfm: true, breaks: false });

        var isDark = window.matchMedia('(prefers-color-scheme: dark)').matches;
        function initMermaid(dark) {
            mermaid.initialize({
                startOnLoad: false,
                theme: dark ? 'dark' : 'default',
                securityLevel: 'strict',
                suppressErrorRendering: true,
                gantt: {
                    fontSize: 13,
                    sectionFontSize: 13,
                    barHeight: 26,
                    barGap: 6,
                    topPadding: 56,
                    leftPadding: 150,
                    rightPadding: 80,
                    useWidth: 960,
                    numberSectionStyles: 2
                },
                themeVariables: dark ? {
                    titleColor: '#e6edf3',
                    textColor: '#e6edf3',
                    gridColor: '#30363d',
                    sectionBkgColor: '#161b22',
                    altSectionBkgColor: '#0d1117',
                    sectionBkgColor2: '#161b22',
                    taskBkgColor: '#1f6feb',
                    taskBorderColor: '#58a6ff',
                    taskTextColor: '#ffffff',
                    taskTextLightColor: '#ffffff',
                    taskTextDarkColor: '#e6edf3',
                    taskTextOutsideColor: '#e6edf3',
                    activeTaskBkgColor: '#238636',
                    activeTaskBorderColor: '#3fb950',
                    doneTaskBkgColor: '#30363d',
                    doneTaskBorderColor: '#8b949e',
                    critBkgColor: '#da3633',
                    critBorderColor: '#f85149',
                    todayLineColor: '#f0883e'
                } : {
                    titleColor: '#24292f',
                    textColor: '#24292f',
                    gridColor: '#d0d7de',
                    sectionBkgColor: '#f6f8fa',
                    altSectionBkgColor: '#ffffff',
                    sectionBkgColor2: '#f6f8fa',
                    taskBkgColor: '#0969da',
                    taskBorderColor: '#0550ae',
                    taskTextColor: '#ffffff',
                    taskTextLightColor: '#ffffff',
                    taskTextDarkColor: '#24292f',
                    taskTextOutsideColor: '#24292f',
                    activeTaskBkgColor: '#1a7f37',
                    activeTaskBorderColor: '#116329',
                    doneTaskBkgColor: '#eaeef2',
                    doneTaskBorderColor: '#8c959f',
                    critBkgColor: '#cf222e',
                    critBorderColor: '#a40e26',
                    todayLineColor: '#bc4c00'
                }
            });
        }
        initMermaid(isDark);

        window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', function(e) {
            isDark = e.matches;
            initMermaid(isDark);
            rerenderMermaidForTheme();
        });

        var _mermaidId = 0;
        var _renderGen = 0;
        var _assetVersion = 0;
        var _activeExpandedMermaid = null;
        var _mermaidResizeRaf = 0;
        const content = document.getElementById('content');
        const loading = document.getElementById('loading');

        function isBlockedLinkScheme(href) {
            return /^(javascript|vbscript|data):/i.test((href || '').trim());
        }

        function getAnchorHref(a) {
            if (typeof a.href === 'string') return a.href;
            if (a.href && typeof a.href.baseVal === 'string' && a.href.baseVal.trim()) {
                try {
                    return new URL(a.href.baseVal.trim(), _baseDir || document.baseURI).href;
                } catch (e) {
                    return a.href.baseVal.trim();
                }
            }
            return '';
        }

        content.addEventListener('click', function(e) {
            if (e.defaultPrevented || e.button !== 0) return;
            var a = e.target && e.target.closest ? e.target.closest('a[href]') : null;
            if (!a) return;
            var rawHref = (a.getAttribute('href') || '').trim();
            if (!rawHref) return;
            if (isBlockedLinkScheme(rawHref)) {
                e.preventDefault();
                return;
            }
            var resolvedHref = getAnchorHref(a);
            if (!resolvedHref) return;
            if (isBlockedLinkScheme(resolvedHref)) {
                e.preventDefault();
                return;
            }
            if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.linkClick) {
                e.preventDefault();
                window.webkit.messageHandlers.linkClick.postMessage(resolvedHref);
            }
        });

        window.addEventListener('resize', function() {
            if (_mermaidResizeRaf) return;
            _mermaidResizeRaf = requestAnimationFrame(function() {
                _mermaidResizeRaf = 0;
                content.querySelectorAll('.mermaid-container').forEach(function(container) {
                    if (typeof container._mermaidFit === 'function') {
                        container._mermaidFit();
                    }
                });
            });
        });

        var MERMAID_MIN_SCALE = 0.05;
        var MERMAID_MAX_SCALE = 4;
        var MERMAID_ZOOM_STEP = 0.25;
        var MERMAID_VIEWPORT_PADDING = 24;

        function clampMermaidScale(scale) {
            return Math.min(MERMAID_MAX_SCALE, Math.max(MERMAID_MIN_SCALE, scale));
        }

        function getMermaidFitScale(viewportWidth, viewportHeight, diagramWidth, diagramHeight) {
            if (viewportWidth <= 0 || viewportHeight <= 0 || diagramWidth <= 0 || diagramHeight <= 0) {
                return 1;
            }
            return clampMermaidScale(
                Math.min(
                    1,
                    Math.max(0, viewportWidth - MERMAID_VIEWPORT_PADDING) / diagramWidth,
                    Math.max(0, viewportHeight - MERMAID_VIEWPORT_PADDING) / diagramHeight
                )
            );
        }

        window.addEventListener('keydown', function(e) {
            if (e.key === 'Escape' && _activeExpandedMermaid) {
                _activeExpandedMermaid.collapse();
            }
        });

        function show() {
            loading.style.display = 'none';
            content.style.display = 'block';
        }

        var _baseDir = '';

        // GitHub-style heading slugs so `#section` links have targets.
        function slugify(text) {
            return text.trim().toLowerCase()
                .replace(/[^\\p{L}\\p{M}\\p{N}\\s_-]/gu, '')
                .replace(/\\s/g, '-');
        }

        function assignHeadingIds() {
            var used = {};
            document.querySelectorAll('[id]').forEach(function(el) { used[el.id] = true; });
            content.querySelectorAll('h1, h2, h3, h4, h5, h6').forEach(function(h) {
                if (h.id) return;
                var base = slugify(h.textContent);
                var slug = base;
                for (var n = 1; used[slug]; n++) slug = base + '-' + n;
                used[slug] = true;
                h.id = slug;
            });
        }

        // Resolve relative src/href against the markdown file's directory.
        function resolveRelative(el, attr) {
            var raw = el.getAttribute(attr);
            if (!raw) return;
            var value = raw.trim();
            if (!value) return;
            if (isBlockedLinkScheme(value)) {
                el.removeAttribute(attr);
                return;
            }
            if (value.startsWith('#')) {
                if (value !== raw) el.setAttribute(attr, value);
                return;
            }
            if (value.startsWith('//')) {
                el.setAttribute(attr, 'https:' + value);
                return;
            }
            try {
                el.setAttribute(attr, new URL(value, _baseDir).href);
            } catch (e) {}
        }

        function cleanFileUrl(urlObj) {
            var clean = new URL(urlObj.href);
            clean.search = '';
            clean.hash = '';
            return clean.href;
        }

        function canonicalFileKey(urlStr) {
            try {
                var u = new URL(urlStr);
                if (u.protocol === 'file:') {
                    return decodeURIComponent(u.pathname);
                }
            } catch (e) {}
            return urlStr;
        }

        function resolveAssetUrl(rawValue, version) {
            var value = (rawValue || '').trim();
            if (!value || value.startsWith('#')) return null;
            if (value.startsWith('//')) {
                return { href: 'https:' + value, localUrl: null };
            }
            try {
                var u = _baseDir ? new URL(value, _baseDir) : new URL(value);
                if (u.protocol === 'file:') {
                    var localUrl = cleanFileUrl(u);
                    u.searchParams.set('_mdv', String(version));
                    return { href: u.href, localUrl: localUrl };
                }
                return { href: u.href, localUrl: null };
            } catch (e) {
                return null;
            }
        }

        // Parse HTML srcset microsyntax without splitting commas embedded inside URLs (e.g. data: URIs).
        function parseSrcset(raw) {
            var entries = [];
            var i = 0;
            var len = raw.length;
            while (i < len) {
                while (i < len && (raw[i] === ',' || /\\s/.test(raw[i]))) i++;
                if (i >= len) break;
                var urlStart = i;
                while (i < len && !/\\s/.test(raw[i])) {
                    if (raw[i] === ',') {
                        var next = raw[i + 1];
                        if (next === undefined || /\\s/.test(next)) break;
                    }
                    i++;
                }
                var urlPart = raw.slice(urlStart, i);
                var descStart = i;
                while (i < len && raw[i] !== ',') i++;
                var descriptor = raw.slice(descStart, i).trim();
                if (urlPart) {
                    entries.push({ url: urlPart, descriptor: descriptor });
                }
                if (i < len && raw[i] === ',') i++;
            }
            return entries;
        }

        function processAssetAttr(el, attr, version, collected) {
            var raw = el.getAttribute(attr);
            if (!raw) return;
            var resolved = resolveAssetUrl(raw, version);
            if (!resolved) return;
            el.setAttribute(attr, resolved.href);
            if (resolved.localUrl) {
                el.setAttribute('data-mdv-' + attr, resolved.localUrl);
                collected[resolved.localUrl] = true;
            }
        }

        function processSrcset(el, version, collected) {
            var raw = el.getAttribute('srcset');
            if (!raw) return;
            var parsed = parseSrcset(raw);
            var updated = [];
            var locals = [];
            for (var i = 0; i < parsed.length; i++) {
                var urlPart = parsed[i].url;
                var descriptor = parsed[i].descriptor;
                var resolved = resolveAssetUrl(urlPart, version);
                if (resolved) {
                    updated.push(descriptor ? (resolved.href + ' ' + descriptor) : resolved.href);
                    if (resolved.localUrl) {
                        locals.push(resolved.localUrl);
                        collected[resolved.localUrl] = true;
                    }
                } else {
                    updated.push(descriptor ? (urlPart + ' ' + descriptor) : urlPart);
                }
            }
            if (updated.length > 0) {
                el.setAttribute('srcset', updated.join(', '));
            }
            if (locals.length > 0) {
                el.setAttribute('data-mdv-srcset', JSON.stringify(locals));
            }
        }

        function collectAndResolveAssets(version) {
            var collected = {};
            var singleAttrs = [
                ['img[src]', 'src'],
                ['source[src]', 'src'],
                ['video[src]', 'src'],
                ['video[poster]', 'poster'],
                ['audio[src]', 'src'],
                ['object[data]', 'data'],
                ['embed[src]', 'src']
            ];
            for (var i = 0; i < singleAttrs.length; i++) {
                var selector = singleAttrs[i][0];
                var attr = singleAttrs[i][1];
                content.querySelectorAll(selector).forEach(function(el) {
                    processAssetAttr(el, attr, version, collected);
                });
            }
            content.querySelectorAll('img[srcset], source[srcset]').forEach(function(el) {
                processSrcset(el, version, collected);
            });
            return Object.keys(collected);
        }

        function bumpUrlVersion(href, version) {
            try {
                var u = new URL(href);
                if (u.protocol !== 'file:') return href;
                u.searchParams.set('_mdv', String(version));
                return u.href;
            } catch (e) {
                return href;
            }
        }

        window.reloadAssets = function(targetUrls) {
            if (Array.isArray(targetUrls) && targetUrls.length === 0) {
                return 0;
            }
            var version = ++_assetVersion;
            var filter = null;
            if (Array.isArray(targetUrls)) {
                filter = {};
                for (var i = 0; i < targetUrls.length; i++) {
                    filter[targetUrls[i]] = true;
                    filter[canonicalFileKey(targetUrls[i])] = true;
                }
            }
            function matchesFilter(localUrl) {
                if (!filter) return true;
                return Boolean(filter[localUrl] || filter[canonicalFileKey(localUrl)]);
            }
            var reloaded = 0;
            var attrs = ['src', 'poster', 'data'];
            for (var a = 0; a < attrs.length; a++) {
                var attr = attrs[a];
                content.querySelectorAll('[data-mdv-' + attr + ']').forEach(function(el) {
                    var localUrl = el.getAttribute('data-mdv-' + attr);
                    if (!matchesFilter(localUrl)) return;
                    var current = el.getAttribute(attr);
                    if (!current) return;
                    el.setAttribute(attr, bumpUrlVersion(current, version));
                    reloaded++;
                    if (attr === 'src' && (el.tagName === 'VIDEO' || el.tagName === 'AUDIO')) {
                        if (typeof el.load === 'function') el.load();
                    } else if (el.tagName === 'SOURCE' && el.parentElement && typeof el.parentElement.load === 'function') {
                        el.parentElement.load();
                    }
                });
            }
            content.querySelectorAll('[data-mdv-srcset]').forEach(function(el) {
                var rawLocals = el.getAttribute('data-mdv-srcset');
                if (filter) {
                    var matched = false;
                    try {
                        var locals = JSON.parse(rawLocals);
                        for (var j = 0; j < locals.length; j++) {
                            if (matchesFilter(locals[j])) { matched = true; break; }
                        }
                    } catch (e) {}
                    if (!matched) return;
                }
                var raw = el.getAttribute('srcset');
                if (!raw) return;
                var parts = parseSrcset(raw).map(function(entry) {
                    var nextHref = bumpUrlVersion(entry.url, version);
                    return entry.descriptor ? (nextHref + ' ' + entry.descriptor) : nextHref;
                });
                el.setAttribute('srcset', parts.join(', '));
                reloaded++;
            });
            return reloaded;
        };

        // `fragment` is already percent-decoded.
        window.scrollToFragment = function(fragment, smooth) {
            if (!fragment) return false;
            var el = document.getElementById(fragment)
                || document.getElementsByName(fragment)[0]
                || document.getElementById(fragment.toLowerCase());
            if (!el) return false;
            el.scrollIntoView({ behavior: smooth ? 'smooth' : 'auto' });
            return true;
        };

        // Mermaid strict mode doesn't support backslash-n for line breaks
        // in labels. Replace them with <br/> tags on each source line,
        // preserving real newlines that separate diagram statements.
        function mermaidNewlines(src) {
            var lines = src.split('\\n');
            for (var i = 0; i < lines.length; i++) {
                lines[i] = lines[i].replace(/\\\\n/g, '<br/>');
            }
            return lines.join('\\n');
        }

        function cleanupMermaidOrphans(id) {
            var ids = id ? ['d' + id, id] : [];
            for (var i = 0; i < ids.length; i++) {
                var node = document.getElementById(ids[i]);
                if (node && !content.contains(node)) {
                    node.remove();
                }
            }
        }

        function cleanupAllMermaidOrphans() {
            Array.from(document.body.children).forEach(function(child) {
                if (child === content || child === loading || child.tagName === 'SCRIPT') return;
                if (
                    (child.id && (child.id.startsWith('dmermaid-') || child.id.startsWith('mermaid-'))) ||
                    child.querySelector('[aria-roledescription="error"]') ||
                    child.getAttribute('aria-roledescription') === 'error'
                ) {
                    child.remove();
                }
            });
        }

        function buildMermaidViewer(svgMarkup) {
            var container = document.createElement('div');
            container.className = 'mermaid-container';
            container.setAttribute('data-mermaid-diagram', 'rendered');

            var toolbar = document.createElement('div');
            toolbar.className = 'mermaid-toolbar';
            toolbar.setAttribute('role', 'toolbar');
            toolbar.setAttribute('aria-label', 'Diagram controls');

            var zoomOutBtn = document.createElement('button');
            zoomOutBtn.type = 'button';
            zoomOutBtn.className = 'mermaid-btn';
            zoomOutBtn.setAttribute('aria-label', 'Zoom out');
            zoomOutBtn.title = 'Zoom out';
            zoomOutBtn.textContent = '−';

            var zoomLabel = document.createElement('span');
            zoomLabel.className = 'mermaid-zoom-label';
            zoomLabel.textContent = '100%';

            var zoomInBtn = document.createElement('button');
            zoomInBtn.type = 'button';
            zoomInBtn.className = 'mermaid-btn';
            zoomInBtn.setAttribute('aria-label', 'Zoom in');
            zoomInBtn.title = 'Zoom in';
            zoomInBtn.textContent = '+';

            var fitBtn = document.createElement('button');
            fitBtn.type = 'button';
            fitBtn.className = 'mermaid-btn';
            fitBtn.setAttribute('aria-label', 'Fit diagram to view');
            fitBtn.title = 'Fit diagram to view';
            fitBtn.textContent = 'Fit';

            var expandBtn = document.createElement('button');
            expandBtn.type = 'button';
            expandBtn.className = 'mermaid-btn';
            expandBtn.setAttribute('aria-label', 'Expand diagram');
            expandBtn.setAttribute('aria-pressed', 'false');
            expandBtn.title = 'Expand diagram';
            expandBtn.textContent = 'Expand';

            toolbar.appendChild(zoomOutBtn);
            toolbar.appendChild(zoomLabel);
            toolbar.appendChild(zoomInBtn);
            toolbar.appendChild(fitBtn);
            toolbar.appendChild(expandBtn);

            var viewport = document.createElement('div');
            viewport.className = 'mermaid-viewport';
            viewport.setAttribute('role', 'img');
            viewport.setAttribute('aria-label', 'Mermaid diagram. Drag to pan or use the toolbar controls to zoom.');
            viewport.tabIndex = 0;

            var stage = document.createElement('div');
            stage.className = 'mermaid-stage';
            stage.innerHTML = svgMarkup;

            viewport.appendChild(stage);
            container.appendChild(toolbar);
            container.appendChild(viewport);

            var state = { scale: 1, x: 0, y: 0, expanded: false, naturalWidth: 0, naturalHeight: 0 };
            var drag = null;
            var prevBodyOverflow = '';

            function applyTransform() {
                stage.style.transform = 'translate(' + state.x + 'px, ' + state.y + 'px) scale(' + state.scale + ')';
                zoomLabel.textContent = Math.round(state.scale * 100) + '%';
            }

            function measureNaturalSize() {
                var svg = stage.querySelector('svg');
                if (!svg) return;
                var width = 0;
                var height = 0;
                if (svg.viewBox && svg.viewBox.baseVal && svg.viewBox.baseVal.width > 0 && svg.viewBox.baseVal.height > 0) {
                    width = svg.viewBox.baseVal.width;
                    height = svg.viewBox.baseVal.height;
                } else {
                    var rect = svg.getBoundingClientRect();
                    width = rect.width / state.scale;
                    height = rect.height / state.scale;
                }
                if (width > 0 && height > 0) {
                    state.naturalWidth = width;
                    state.naturalHeight = height;
                    svg.style.maxWidth = 'none';
                    svg.style.width = width + 'px';
                    svg.style.height = height + 'px';
                }
            }

            function updateInlineHeight() {
                if (state.expanded) {
                    viewport.style.height = '';
                    return;
                }
                if (state.naturalWidth <= 0 || state.naturalHeight <= 0) return;
                var vpWidth = viewport.getBoundingClientRect().width || content.clientWidth || 760;
                var widthFitScale = Math.min(1, Math.max(0, vpWidth - MERMAID_VIEWPORT_PADDING) / state.naturalWidth);
                var fittedHeight = state.naturalHeight * widthFitScale + MERMAID_VIEWPORT_PADDING;
                var maxInlineHeight = Math.max(240, Math.floor(window.innerHeight * 0.7));
                var targetHeight = Math.min(maxInlineHeight, Math.max(140, Math.ceil(fittedHeight)));
                viewport.style.height = targetHeight + 'px';
            }

            function fitToViewport() {
                measureNaturalSize();
                updateInlineHeight();
                var vpRect = viewport.getBoundingClientRect();
                state.scale = getMermaidFitScale(vpRect.width, vpRect.height, state.naturalWidth, state.naturalHeight);
                state.x = 0;
                state.y = 0;
                applyTransform();
            }

            function zoomTo(requestedScale, clientX, clientY) {
                var nextScale = clampMermaidScale(requestedScale);
                if (nextScale === state.scale) return;
                var ratio = nextScale / state.scale;
                var rect = viewport.getBoundingClientRect();
                var anchorX = clientX !== undefined ? (clientX - rect.left - rect.width / 2) : 0;
                var anchorY = clientY !== undefined ? (clientY - rect.top - rect.height / 2) : 0;
                state.scale = nextScale;
                state.x = anchorX - ratio * (anchorX - state.x);
                state.y = anchorY - ratio * (anchorY - state.y);
                applyTransform();
            }

            function setExpanded(next) {
                if (state.expanded === next) return;
                if (next && _activeExpandedMermaid && _activeExpandedMermaid !== controller) {
                    _activeExpandedMermaid.collapse();
                }
                state.expanded = next;
                container.classList.toggle('mermaid-expanded', next);
                expandBtn.setAttribute('aria-pressed', next ? 'true' : 'false');
                expandBtn.setAttribute('aria-label', next ? 'Collapse diagram' : 'Expand diagram');
                expandBtn.title = next ? 'Collapse diagram' : 'Expand diagram';
                expandBtn.textContent = next ? 'Collapse' : 'Expand';
                if (next) {
                    prevBodyOverflow = document.body.style.overflow;
                    document.body.style.overflow = 'hidden';
                    _activeExpandedMermaid = controller;
                } else {
                    document.body.style.overflow = prevBodyOverflow;
                    if (_activeExpandedMermaid === controller) _activeExpandedMermaid = null;
                }
                requestAnimationFrame(fitToViewport);
            }

            var controller = {
                fit: fitToViewport,
                collapse: function() { setExpanded(false); }
            };

            zoomOutBtn.addEventListener('click', function() { zoomTo(state.scale - MERMAID_ZOOM_STEP); });
            zoomInBtn.addEventListener('click', function() { zoomTo(state.scale + MERMAID_ZOOM_STEP); });
            fitBtn.addEventListener('click', fitToViewport);
            expandBtn.addEventListener('click', function() { setExpanded(!state.expanded); });

            viewport.addEventListener('pointerdown', function(e) {
                if (e.button !== 0) return;
                if (viewport.setPointerCapture) viewport.setPointerCapture(e.pointerId);
                drag = { pointerId: e.pointerId, startX: e.clientX, startY: e.clientY, viewX: state.x, viewY: state.y };
                viewport.classList.add('is-dragging');
            });
            viewport.addEventListener('pointermove', function(e) {
                if (!drag || drag.pointerId !== e.pointerId) return;
                state.x = drag.viewX + (e.clientX - drag.startX);
                state.y = drag.viewY + (e.clientY - drag.startY);
                applyTransform();
            });
            function stopDrag(e) {
                if (!drag || drag.pointerId !== e.pointerId) return;
                drag = null;
                viewport.classList.remove('is-dragging');
                if (viewport.hasPointerCapture && viewport.hasPointerCapture(e.pointerId)) {
                    viewport.releasePointerCapture(e.pointerId);
                }
            }
            viewport.addEventListener('pointerup', stopDrag);
            viewport.addEventListener('pointercancel', stopDrag);

            viewport.addEventListener('wheel', function(e) {
                if (!e.ctrlKey && !e.metaKey) return;
                e.preventDefault();
                var factor = e.deltaY < 0 ? 1.12 : 0.89;
                zoomTo(state.scale * factor, e.clientX, e.clientY);
            }, { passive: false });

            viewport.addEventListener('keydown', function(e) {
                if (e.metaKey || e.ctrlKey || e.altKey) return;
                var moves = { ArrowLeft: [24, 0], ArrowRight: [-24, 0], ArrowUp: [0, 24], ArrowDown: [0, -24] };
                if (moves[e.key]) {
                    e.preventDefault();
                    state.x += moves[e.key][0];
                    state.y += moves[e.key][1];
                    applyTransform();
                } else if (e.key === '+' || e.key === '=') {
                    e.preventDefault();
                    zoomTo(state.scale + MERMAID_ZOOM_STEP);
                } else if (e.key === '-') {
                    e.preventDefault();
                    zoomTo(state.scale - MERMAID_ZOOM_STEP);
                } else if (e.key === '0') {
                    e.preventDefault();
                    fitToViewport();
                }
            });

            container._mermaidFit = fitToViewport;
            container._mermaidStage = stage;
            return container;
        }

        async function rerenderMermaidForTheme() {
            var gen = _renderGen;
            var containers = content.querySelectorAll('.mermaid-container');
            for (var i = 0; i < containers.length; i++) {
                if (gen !== _renderGen) return;
                var container = containers[i];
                var source = container._mermaidSource;
                if (!source || !content.contains(container)) continue;
                var id = 'mermaid-' + (++_mermaidId);
                try {
                    var result = await mermaid.render(id, source);
                    cleanupMermaidOrphans(id);
                    if (gen !== _renderGen || !content.contains(container)) return;
                    if (container._mermaidStage) {
                        container._mermaidStage.innerHTML = result.svg;
                        container._mermaidFit();
                    }
                } catch (e) {
                    cleanupMermaidOrphans(id);
                }
            }
            cleanupAllMermaidOrphans();
        }

        async function renderMermaidBlocks(gen) {
            var blocks = content.querySelectorAll('pre code.language-mermaid');
            for (var i = 0; i < blocks.length; i++) {
                if (gen !== _renderGen) return;
                var block = blocks[i];
                var pre = block.parentElement;
                if (!pre || !content.contains(pre)) continue;
                var source = mermaidNewlines(block.textContent);
                var id = 'mermaid-' + (++_mermaidId);
                try {
                    var result = await mermaid.render(id, source);
                    cleanupMermaidOrphans(id);
                    if (gen !== _renderGen || !content.contains(pre)) return;
                    var container = buildMermaidViewer(result.svg);
                    container._mermaidSource = source;
                    pre.replaceWith(container);
                    container._mermaidFit();
                } catch (e) {
                    cleanupMermaidOrphans(id);
                    if (gen === _renderGen && content.contains(pre)) {
                        pre.classList.add('mermaid-error');
                        var msg = document.createElement('p');
                        msg.className = 'mermaid-error-message';
                        msg.setAttribute('role', 'alert');
                        msg.textContent = 'Could not render Mermaid diagram: ' + (e && e.message ? e.message : String(e));
                        pre.parentNode.insertBefore(msg, pre);
                    }
                }
            }
            cleanupAllMermaidOrphans();
        }
        // resetScroll: new document (start at top or at `fragment`);
        // otherwise a live reload of the same file keeps its scroll position.
        window.renderMarkdown = function(text, baseDir, resetScroll, fragment) {
            if (_activeExpandedMermaid) {
                _activeExpandedMermaid.collapse();
            }
            _baseDir = baseDir || '';
            var gen = ++_renderGen;
            var assetVersion = ++_assetVersion;
            const scrollY = resetScroll ? 0 : window.scrollY;
            cleanupAllMermaidOrphans();
            content.innerHTML = marked.parse(text);
            assignHeadingIds();

            var localAssets = collectAndResolveAssets(assetVersion);
            if (_baseDir) {
                content.querySelectorAll('a[href]').forEach(function(a) { resolveRelative(a, 'href'); });
            }

            content.querySelectorAll('pre code').forEach(function(block) {
                if (!block.classList.contains('language-mermaid')) {
                    hljs.highlightElement(block);
                }
            });

            content.querySelectorAll('input[type="checkbox"]').forEach(function(cb) {
                cb.disabled = true;
            });

            show();
            if (!scrollToFragment(fragment, false)) window.scrollTo(0, scrollY);

            // Mermaid diagrams change layout once rendered; re-anchor afterwards.
            renderMermaidBlocks(gen).then(function() {
                if (gen !== _renderGen) return;
                if (fragment) scrollToFragment(fragment, false);
                if (_findQuery) findInPage(_findQuery);
            });

            if (_findQuery) findInPage(_findQuery);
            return localAssets;
        };

        /* ---- Find-in-page ---- */
        var _findMarks = [];
        var _findIndex = -1;
        var _findQuery = '';

        function clearFindMarks() {
            for (var i = 0; i < _findMarks.length; i++) {
                var mark = _findMarks[i];
                var parent = mark.parentNode;
                if (parent) {
                    parent.replaceChild(document.createTextNode(mark.textContent), mark);
                    parent.normalize();
                }
            }
            _findMarks = [];
            _findIndex = -1;
        }

        function updateCurrentHighlight() {
            for (var i = 0; i < _findMarks.length; i++) {
                _findMarks[i].className = (i === _findIndex) ? 'find-highlight find-current' : 'find-highlight';
            }
            if (_findIndex >= 0 && _findIndex < _findMarks.length) {
                _findMarks[_findIndex].scrollIntoView({ behavior: 'smooth', block: 'center' });
            }
        }

        function result() {
            return JSON.stringify({ total: _findMarks.length, current: _findIndex });
        }

        window.findInPage = function(query) {
            clearFindMarks();
            _findQuery = query || '';
            if (!_findQuery) return result();

            var walker = document.createTreeWalker(content, NodeFilter.SHOW_TEXT, {
                acceptNode: function(node) {
                    var el = node.parentElement;
                    if (!el) return NodeFilter.FILTER_REJECT;
                    if (el.closest('.mermaid-toolbar, svg, style, script, code.language-mermaid')) {
                        return NodeFilter.FILTER_REJECT;
                    }
                    return NodeFilter.FILTER_ACCEPT;
                }
            });
            var nodes = [];
            while (walker.nextNode()) nodes.push(walker.currentNode);
            var lower = _findQuery.toLowerCase();
            for (var i = 0; i < nodes.length; i++) {
                var node = nodes[i];
                var text = node.textContent;
                var lt = text.toLowerCase();
                var pos = 0, frags = [], last = 0;
                while ((pos = lt.indexOf(lower, pos)) !== -1) {
                    if (pos > last) frags.push(document.createTextNode(text.substring(last, pos)));
                    var mark = document.createElement('mark');
                    mark.className = 'find-highlight';
                    mark.textContent = text.substring(pos, pos + _findQuery.length);
                    frags.push(mark);
                    _findMarks.push(mark);
                    last = pos + _findQuery.length;
                    pos = last;
                }
                if (frags.length > 0) {
                    if (last < text.length) frags.push(document.createTextNode(text.substring(last)));
                    var parent = node.parentNode;
                    for (var j = 0; j < frags.length; j++) parent.insertBefore(frags[j], node);
                    parent.removeChild(node);
                }
            }
            _findIndex = _findMarks.length > 0 ? 0 : -1;
            updateCurrentHighlight();
            return result();
        };

        window.findNext = function() {
            if (_findMarks.length === 0) return result();
            _findIndex = (_findIndex + 1) % _findMarks.length;
            updateCurrentHighlight();
            return result();
        };

        window.findPrev = function() {
            if (_findMarks.length === 0) return result();
            _findIndex = (_findIndex - 1 + _findMarks.length) % _findMarks.length;
            updateCurrentHighlight();
            return result();
        };

        window.clearFind = function() {
            _findQuery = '';
            clearFindMarks();
            return result();
        };
    })();
    </script>
    </body>
    </html>
    """
}
