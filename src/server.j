# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <jennifer@mplx.dev>
# pragma-jennifer-version: >=0.26.0

/**
 * The website, served by Jennifer's own `httpd` engine.
 *
 * Pages are rendered once at start-up and answered from memory; everything
 * under `public/` is handed to the engine's static file server. A pool of
 * spawned workers pulls from the same accept queue, and a trapped SIGINT /
 * SIGTERM drains the server before the process exits.
 * @module server
 * @author mplx <jennifer@mplx.dev>
 * @license LGPL-3.0-only
 */

use httpd;
use fs;
use path;
use strings;
use convert;
use maps;
use kv;
use hash;
use encoding;
use json;
use io;
use os;
use task;
use time;
use lists;
use meta;

import "./content.j" as content;
import "./downloads.j" as downloads;
import "./redirects.j" as redirects;
import "./render.j" as render;
import "ansi.j" as ansi;

/**
 * One rendered page: the URL it answers on, the template that builds it, and
 * the key under `/pages` whose title and description it wears. The words live
 * in the content tree so every language carries its own.
 * @field path {string} the URL path it answers on, without a language base
 * @field template {string} the page template's name, without the .html suffix
 * @field page {string} the key under /pages in the content tree
 */
export def struct Route {
    path as string,
    template as string,
    page as string
};

def const ROUTES as list of Route init [
    Route{path: "/", template: "home", page: "home"},
    Route{path: "/install", template: "install", page: "install"},
    Route{path: "/showcase", template: "showcase", page: "showcase"},
    Route{path: "/projects", template: "projects", page: "projects"},
    Route{path: "/press", template: "press", page: "press"}
];

# Every page lives under a language base. English is the only one so far; a
# second language is a content file and one more entry here.
def const LANGUAGES as list of string init ["en"];
def const DEFAULT_LANG as string init "en";

def const ASSET_MAX_AGE as int init 3600;
def const LONG_MAX_AGE as int init 604800;

# --- rendering --------------------------------------------------------------

# The URL a route answers on in a given language: "/en", "/en/install".
func localPath(lang as string, route as string) {
    return normalize("/" + $lang + $route);
}

func pageData(data as json.Value, r as Route, lang as string) {
    def base as string init "/" + $lang;
    def d as json.Value init $data;
    $d = json.set($d, "/page", json.map());
    def at as string init "/pages/" + $r.page;
    $d = json.set($d, "/page/title", json.asString($data, $at + "/title"));
    $d = json.set($d, "/page/description", json.asString($data, $at + "/description"));
    $d = json.set($d, "/page/lang", $lang);
    $d = json.set($d, "/page/base", $base);
    $d = json.set($d, "/page/route", $r.path);
    $d = json.set($d, "/page/path", localPath($lang, $r.path));
    $d = json.set($d, "/page/canonical", json.asString($data, "/site/baseUrl") + $base + $r.path);
    $d = json.set($d, "/page/homeExamples", content.homeExamples($data));

    return $d;
}

# A short digest of the stylesheet and the two scripts. It rides along on their
# URLs, so a deploy that changes one changes its address too: a reader whose
# browser is holding an hour-old copy of the CSS gets the new one on the next
# page load instead of the old design over the new markup.
func assetTag(root as string) {
    def parts as list of string init [];
    for (def f in ["css/site.css", "js/site.js", "js/theme.js"]) {
        def full as string init path.join($root, "public", $f);
        if (fs.isFile($full)) {
            $parts[] = fs.readString($full);
        }
    }
    def sum as bytes init hash.compute(
        "sha256",
        convert.bytesFromString("utf-8", strings.join($parts, "\n")));
    return strings.substring(encoding.toText("hex", $sum), 0, 10);
}

# --- validators -------------------------------------------------------------

# An ETag over the bytes of a page. Content, not a timestamp: two containers
# built from the same commit hand out the same tag, so a reader who switches
# replicas mid-visit revalidates instead of re-downloading, and a rebuild that
# changed nothing costs nobody a byte. `httpd.etag` quotes it and compares it;
# what a tag is made of is still the application's choice, and for a page held
# in memory a hash of the page is the honest one.
func tagOf(b as bytes) {
    def sum as bytes init hash.compute("sha256", $b);
    return strings.substring(encoding.toText("hex", $sum), 0, 16);
}

func tagOfText(s as string) {
    return tagOf(convert.bytesFromString("utf-8", $s));
}

# The pages are rendered once and held in memory, so their tags are too.
func pageTags(pages as map of string to string) {
    def out as map of string to string init {};
    for (def k in maps.keys($pages)) {
        $out[$k] = tagOfText($pages[$k]);
    }
    return $out;
}

# The content tree, stamped with what the templates need to know about this
# particular build of the site.
func siteData(root as string) {
    return json.set(content.load($root), "/site/assets", assetTag($root));
}

func buildPages(root as string) {
    def out as map of string to string init {};
    for (def lang in LANGUAGES) {
        def data as json.Value init siteData($root);
        def local as json.Value init content.localize($data, "/" + $lang);
        for (def r in ROUTES) {
            $out[localPath($lang, $r.path)] = render.page(
                $root,
                $r.template,
                pageData($local, $r, $lang));
        }
    }
    return $out;
}

func buildNotFound(root as string) {
    def data as json.Value init siteData($root);
    def r as Route init Route{path: "/404", template: "notfound", page: "notFound"};
    def local as json.Value init content.localize($data, "/" + DEFAULT_LANG);
    return render.page($root, "notfound", pageData($local, $r, DEFAULT_LANG));
}

/**
 * Everything a worker needs to answer a request, built once before the pool
 * starts: the rendered pages, the validator for each of them, and the same for
 * every file under public/.
 * @field root {string} the project root
 * @field pages {map of string to string} URL path -> rendered HTML
 * @field pageTags {map of string to string} URL path -> ETag
 * @field notFound {string} the rendered 404 page
 * @field sitemap {string} the generated sitemap.xml
 * @field downloads {kv.Store} the release-lookup cache, shared by every worker
 * @field dev {bool} re-render content and templates on every request
 */
def struct Site {
    root as string,
    pages as map of string to string,
    pageTags as map of string to string,
    notFound as string,
    sitemap as string,
    downloads as kv.Store,
    dev as bool
};

func buildSite(root as string, dev as bool, downloads as kv.Store) {
    def pages as map of string to string init buildPages($root);
    return Site{
        root: $root,
        pages: $pages,
        pageTags: pageTags($pages),
        notFound: buildNotFound($root),
        sitemap: buildSitemap(siteData($root)),
        downloads: $downloads,
        dev: $dev
    };
}

func buildSitemap(data as json.Value) {
    def base as string init json.asString($data, "/site/baseUrl");
    def parts as list of string init [];
    $parts[] = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n";
    $parts[] = "<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n";
    for (def lang in LANGUAGES) {
        for (def r in ROUTES) {
            $parts[] = "  <url><loc>" + $base + "/" + $lang + $r.path + "</loc></url>\n";
        }
    }
    $parts[] = "</urlset>\n";
    return strings.join($parts, "");
}

# --- request handling -------------------------------------------------------

# Trailing slashes are the same page; an empty path is the root.
func normalize(p as string) {
    if ($p == "") {
        return "/";
    }
    if (len($p) > 1 and strings.endsWith($p, "/")) {
        return strings.substring($p, 0, len($p) - 1);
    }
    return $p;
}

# The file under public/ a request names, or "" when there is none. serveDir
# does its own containment check; this one decides between a static file and
# the 404 page, so it has to be just as careful.
func assetFor(root as string, p as string) {
    if (strings.contains($p, "..") or strings.contains($p, "\\")) {
        return "";
    }
    if (not strings.startsWith($p, "/") or $p == "/") {
        return "";
    }
    def full as string init path.join($root, "public", strings.substring($p, 1));
    if (fs.isFile($full)) {
        return $full;
    }
    return "";
}

# The best supported language for an Accept-Language header. Browsers send the
# list in preference order, so the first supported primary subtag wins; q-values
# are not weighed (with one language there is nothing to weigh).
func negotiate(header as string) {
    if ($header == "") {
        return DEFAULT_LANG;
    }
    for (def part in strings.split($header, ",")) {
        def tag as string init strings.lower(strings.trim($part));
        def semicolon as int init strings.indexOf($tag, ";");
        if ($semicolon >= 0) {
            $tag = strings.substring($tag, 0, $semicolon);
        }
        def dash as int init strings.indexOf($tag, "-");
        if ($dash >= 0) {
            $tag = strings.substring($tag, 0, $dash);
        }
        if (lists.contains(LANGUAGES, $tag)) {
            return $tag;
        }
    }
    return DEFAULT_LANG;
}

# Paths that moved within this site. `isLegacyRoute` covers the flat route URLs,
# which simply gain a language base; this is for the ones that do not - the root
# document among them, which belongs to the site now rather than to the manual
# that used to be served here.
def const MOVED_HERE as map of string to string init {"/index.html": "/"};

# A route path this server knows, without its language base - the flat URLs the
# site used before it grew a language directory.
func isLegacyRoute(p as string) {
    for (def r in ROUTES) {
        if ($r.path != "/" and $r.path == $p) {
            return true;
        }
    }
    return false;
}

func redirect(req as httpd.Request, target as string, status as int) {
    httpd.setHeader($req, "Location", $target);
    httpd.setHeader($req, "Content-Type", "text/plain; charset=utf-8");
    httpd.respond($req, $status, $target + "\n");
}

func cacheFor(p as string, dev as bool) {
    if ($dev) {
        return "no-store";
    }
    if (strings.startsWith($p, "/fonts/") or strings.startsWith($p, "/img/")) {
        return "public, max-age=" + convert.toString(LONG_MAX_AGE);
    }
    return "public, max-age=" + convert.toString(ASSET_MAX_AGE);
}

# The engine adds no Server header of its own - httpd's deliberate default is
# that you opt *in* to advertising your stack. This site opts in: it is the
# language's own front door, and the colophon already names the engine.
#
# In the `web` framework the same thing is a `before` middleware:
#
#     func stampServer(ctx as web.Context) {
#         web.setHeader($ctx, "Server", "Jennifer/0.25.0");
#         return true;
#     }
#     $app = web.before($app, stampServer);
#
# On the bare engine, this helper is that middleware: every answer goes
# through it.
func commonHeaders(req as httpd.Request) {
    httpd.setHeader($req, "Server", "Jennifer/" + meta.VERSION);
    httpd.setHeader($req, "X-Powered-By", "Jennifer httpd + tengine");
    httpd.setHeader($req, "X-Content-Type-Options", "nosniff");
    httpd.setHeader($req, "Referrer-Policy", "strict-origin-when-cross-origin");
    httpd.setHeader(
        $req,
        "Content-Security-Policy",
        "default-src 'self'; img-src 'self' data:; style-src 'self'; font-src 'self'; " +
            "script-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'");
}

# A page is cheap to hold and expensive to resend. It goes out with its own
# ETag, so the five minutes of freshness above are followed by a conditional
# request and - for a page that did not change across a deploy - an empty 304.
# Only a 200 can be answered that way: a 404 body is not what the reader is
# holding a copy of.
func sendPage(req as httpd.Request, status as int, body as string, tag as string) {
    httpd.setHeader($req, "Content-Type", "text/html; charset=utf-8");
    httpd.setHeader($req, "Cache-Control", "public, max-age=300");
    if ($status == 200 and $tag != "" and httpd.etag($req, $tag)) {
        return;
    }
    httpd.respond($req, $status, $body);
}

func handle(req as httpd.Request, site as Site) {
    def s as Site init $site;
    if ($s.dev) {
        $s = buildSite($s.root, true, $s.downloads);
    }
    def root as string init $s.root;

    def method as string init httpd.method($req);
    def p as string init normalize(httpd.path($req));
    commonHeaders($req);

    if ($method != "GET" and $method != "HEAD") {
        httpd.setHeader($req, "Allow", "GET, HEAD");
        httpd.respond($req, 405, "405 method not allowed\n");
        return;
    }

    # The entrance negotiates a language and sends the reader into it; the
    # answer varies by header, so say so for the caches in between.
    if ($p == "/") {
        httpd.setHeader($req, "Vary", "Accept-Language");
        httpd.setHeader($req, "Cache-Control", "no-cache");
        redirect($req, "/" + negotiate(httpd.header($req, "Accept-Language")) + "/", 302);
        return;
    }

    # The flat URLs this site was born with keep working, permanently moved.
    if (isLegacyRoute($p)) {
        redirect($req, "/" + DEFAULT_LANG + $p, 301);
        return;
    }

    # Same-site moves. The target may itself redirect - "/" negotiates a
    # language - which is correct: the old path is permanently the site root,
    # and which language that resolves to is per-visitor.
    if (maps.has(MOVED_HERE, $p)) {
        redirect($req, MOVED_HERE[$p], 301);
        return;
    }

    # A download link written once should keep working after every release, so
    # the site owns the URL and resolves the newest asset behind it. 302, not
    # 301: where it points changes with each release.
    if ($p == "/download" or strings.startsWith($p, "/download/")) {
        def alias as string init "";
        if (len($p) > 10) {
            $alias = strings.substring($p, 10);
        }
        httpd.setHeader($req, "Cache-Control", "no-cache");
        redirect($req, downloads.target($s.downloads, $alias), 302);
        return;
    }

    # The manual was served from this domain before it moved to the docs host,
    # and the links are still out there. Answer them with a 301 rather than a
    # 404, so a reader lands on the page they asked for and a search engine
    # moves the old page's standing across instead of returning to us.
    def moved as string init redirects.target($p);
    if ($moved != "") {
        redirect($req, $moved, 301);
        return;
    }

    if (maps.has($s.pages, $p)) {
        sendPage($req, 200, $s.pages[$p], $s.pageTags[$p]);
        return;
    }

    if ($p == "/healthz") {
        httpd.setHeader($req, "Content-Type", "text/plain; charset=utf-8");
        httpd.respond($req, 200, "ok\n");
        return;
    }

    if ($p == "/sitemap.xml") {
        httpd.setHeader($req, "Content-Type", "application/xml; charset=utf-8");
        httpd.respond($req, 200, $s.sitemap);
        return;
    }

    # serveDirEtag is serveDir plus a content-hash ETag, cached by mtime and
    # size, so a file is hashed once rather than per request - and two replicas
    # serving the same bytes agree, which the Last-Modified it also sends cannot.
    if (assetFor($root, $p) != "") {
        httpd.setHeader($req, "Cache-Control", cacheFor($p, $s.dev));
        httpd.serveDirEtag($req, path.join($root, "public"));
        return;
    }

    sendPage($req, 404, $s.notFound, "");
}

# Answer a request whose handler threw. Never leave one unanswered: the engine
# would 500 it after a minute, holding the connection open until then.
func fail(req as httpd.Request, message as string) {
    io.printf("  request failed: %s\n", $message);
    try {
        httpd.respond($req, 500, "500 internal server error\n");
    } catch (e) {
        io.printf("  (the request had already been answered)\n");
    }
}

# One worker: pull a request, answer it, repeat until the server drains.
func worker(srv as httpd.Server, site as Site) {
    def running as bool init true;
    while ($running) {
        try {
            def req as httpd.Request init httpd.accept($srv);
            try {
                handle($req, $site);
            } catch (e) {
                fail($req, $e.message);
            }
        } catch (e) {
            # accept only fails once the server has been shut down
            $running = false;
        }
    }
}

# --- entry point ------------------------------------------------------------

func banner(addr as string, workers as int, dev as bool) {
    def mode as string init "static";
    if ($dev) {
        $mode = "dev (re-rendering every request)";
    }
    def where as string init "http://" + $addr + "/";
    if (strings.startsWith($addr, "unix:")) {
        $where = "unix socket " + strings.substring($addr, 5);
    }
    io.printf("\n  %s  %s\n", ansi.red(ansi.bold("jennifer")), ansi.dim("website"));
    io.printf("  %s  %s\n", ansi.dim("serving "), $where);
    io.printf("  %s  %d\n", ansi.dim("workers "), $workers);
    io.printf("  %s  %s\n", ansi.dim("mode    "), $mode);
    io.printf(
        "  %s  %d documentation paths -> %s\n",
        ansi.dim("moved   "),
        redirects.count(),
        redirects.DOCS_HOST);
    io.printf(
        "  %s  %d download aliases -> the newest release\n",
        ansi.dim("download"),
        downloads.count());
    io.printf("  %s\n\n", ansi.dim("ctrl-c to stop"));
}

/**
 * Render the site and serve it until a signal arrives.
 * @param root {string} the project root directory
 * @param addr {string} the listen address, host:port or unix:/path
 * @param workers {int} how many accept loops to spawn
 * @param dev {bool} re-read content and templates on every request
 * @return {null}
 */
export func run(root as string, addr as string, workers as int, dev as bool) {
    # One cache for the release lookups, opened here and shared by every worker:
    # a kv handle carries its backing map across a value copy, across `spawn`
    # and across the module boundary into downloads.j.
    def site as Site init buildSite($root, $dev, kv.open());

    def srv as httpd.Server init httpd.listen($addr);
    banner(httpd.address($srv), $workers, $dev);

    def pool as list of task of null init [];
    for (def i in 0..$workers) {
        def w as task of null init spawn {
            worker($srv, $site);
        };
        $pool[] = $w;
    }

    os.catchSignal("int");
    os.catchSignal("term");
    def stop as bool init false;
    while (not $stop) {
        if (os.gotSignal("int") or os.gotSignal("term")) {
            $stop = true;
        } else {
            time.sleep(time.fromMilliseconds(150));
        }
    }

    io.printf("\n  %s\n", ansi.dim("draining ..."));
    httpd.shutdown($srv);
    task.waitAll($pool);
    io.printf("  %s\n\n", ansi.dim("stopped"));
    return;
}
