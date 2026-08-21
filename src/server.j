# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <jennifer@mplx.dev>
# pragma-jennifer-version: >=0.25.0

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
 * One rendered page: which template builds it and how it presents itself.
 * @field path {string} the URL path it answers on
 * @field template {string} the page template's name, without the .html suffix
 * @field title {string} the document title
 * @field description {string} the meta description and social card text
 */
export def struct Route {
    path as string,
    template as string,
    title as string,
    description as string
};

def const ROUTES as list of Route init [
    Route{
        path: "/",
        template: "home",
        title: "Jennifer programming language - batteries included",
        description: "Jennifer is a batteries-included interpreted programming language: " +
            "41 built-in libraries and 72 modules - over 1,800 functions, constants and " +
            "types - in one self-contained static binary."
    },
    Route{
        path: "/install",
        template: "install",
        title: "Install - Jennifer programming language",
        description: "Install the Jennifer programming language on Arch, Debian or any Linux " +
            "from a tarball, or build both binaries from source."
    },
    Route{
        path: "/showcase",
        template: "showcase",
        title: "Showcase - Jennifer programming language",
        description: "Ten real programs in the Jennifer programming language - each one " +
            "linted, run, and shown with the output it produced."
    }
];

# Every page lives under a language base. English is the only one so far; a
# second language is a directory of content and one more entry here.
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
    $d = json.set($d, "/page/title", $r.title);
    $d = json.set($d, "/page/description", $r.description);
    $d = json.set($d, "/page/lang", $lang);
    $d = json.set($d, "/page/base", $base);
    $d = json.set($d, "/page/route", $r.path);
    $d = json.set($d, "/page/path", localPath($lang, $r.path));
    $d = json.set($d, "/page/canonical", json.asString($data, "/site/baseUrl") + $base + $r.path);
    $d = json.set($d, "/page/homeExamples", content.homeExamples($data));
    return $d;
}

func buildPages(root as string, data as json.Value) {
    def out as map of string to string init {};
    for (def lang in LANGUAGES) {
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

func buildNotFound(root as string, data as json.Value) {
    def r as Route init Route{
        path: "/404",
        template: "notfound",
        title: "Not found - Jennifer programming language",
        description: "No such page."
    };
    def local as json.Value init content.localize($data, "/" + DEFAULT_LANG);
    return render.page($root, "notfound", pageData($local, $r, DEFAULT_LANG));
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

func cacheFor(p as string) {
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

func sendPage(req as httpd.Request, status as int, body as string) {
    httpd.setHeader($req, "Content-Type", "text/html; charset=utf-8");
    httpd.setHeader($req, "Cache-Control", "public, max-age=300");
    httpd.respond($req, $status, $body);
}

func handle(
    req as httpd.Request,
    root as string,
    pages as map of string to string,
    notFound as string,
    sitemap as string,
    dev as bool) {
    def live as map of string to string init $pages;
    def live404 as string init $notFound;
    if ($dev) {
        def data as json.Value init content.load($root);
        $live = buildPages($root, $data);
        $live404 = buildNotFound($root, $data);
    }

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
        redirect($req, downloads.target($alias), 302);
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

    if (maps.has($live, $p)) {
        sendPage($req, 200, $live[$p]);
        return;
    }

    if ($p == "/healthz") {
        httpd.setHeader($req, "Content-Type", "text/plain; charset=utf-8");
        httpd.respond($req, 200, "ok\n");
        return;
    }

    if ($p == "/sitemap.xml") {
        httpd.setHeader($req, "Content-Type", "application/xml; charset=utf-8");
        httpd.respond($req, 200, $sitemap);
        return;
    }

    if (assetFor($root, $p) != "") {
        httpd.setHeader($req, "Cache-Control", cacheFor($p));
        httpd.serveDir($req, path.join($root, "public"));
        return;
    }

    sendPage($req, 404, $live404);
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
func worker(
    srv as httpd.Server,
    root as string,
    pages as map of string to string,
    notFound as string,
    sitemap as string,
    dev as bool) {
    def running as bool init true;
    while ($running) {
        try {
            def req as httpd.Request init httpd.accept($srv);
            try {
                handle($req, $root, $pages, $notFound, $sitemap, $dev);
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
    def data as json.Value init content.load($root);
    def pages as map of string to string init buildPages($root, $data);
    def notFound as string init buildNotFound($root, $data);
    def sitemap as string init buildSitemap($data);

    def srv as httpd.Server init httpd.listen($addr);
    banner(httpd.address($srv), $workers, $dev);

    def pool as list of task of null init [];
    for (def i in 0..$workers) {
        def w as task of null init spawn {
            worker($srv, $root, $pages, $notFound, $sitemap, $dev);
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
