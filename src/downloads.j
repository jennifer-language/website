# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <jennifer@mplx.dev>
# pragma-jennifer-version: >=0.25.0

/**
 * Stable download URLs that follow the newest release.
 *
 * Every release asset carries its version in the filename
 * (`jennifer-0.25.0-setup.exe`), so GitHub's own
 * `/releases/latest/download/<name>` shortcut cannot be used - the name is not
 * stable. This module supplies the missing indirection: `/download/<alias>` on
 * this site resolves the newest tag and sends the visitor to that release's
 * asset, so a link written once keeps working after every release.
 *
 * The tag is read from the GitHub API and cached, because a download link must
 * not cost a round trip to a third party on every click. Every failure - no
 * network, a rate limit, a shape the API changed - falls back to the releases
 * page, which is a page a human can always finish the job from. A download link
 * on this site is therefore never dead, only sometimes one click longer.
 * @module downloads
 * @author mplx <jennifer@mplx.dev>
 * @license LGPL-3.0-only
 */
use strings;
use maps;
use json;
use kv;
use os;
use path;

import "http.j" as http;

/** Where a visitor lands when the newest tag cannot be resolved. */
export def const RELEASES as string init "https://github.com/jennifer-language/jennifer/releases";

def const API as string init "https://api.github.com/repos/jennifer-language/jennifer" +
    "/releases/latest";
def const DOWNLOAD as string init "https://github.com/jennifer-language/jennifer" +
    "/releases/download/";

# How long a resolved tag is trusted, and how long the lookup may take. A
# release happens rarely; a visitor waits in real time.
def const TAG_TTL_SECONDS as int init 1800;
def const LOOKUP_TIMEOUT_MS as int init 4000;
def const LOOKUP_MAX_BYTES as int init 262144;
def const CACHE_KEY as string init "github:latest-tag";
def const CACHE_FILE as string init "jennifer-site-downloads.kv";

# alias -> the asset's filename in a release, with the tag left to fill in.
# Raw strings: `{tag}` in a cooked string would be an interpolation slot.
def const ASSETS as map of string to string init {
    "windows-setup": 'jennifer-{tag}-setup.exe',
    "windows-zip": 'jennifer-{tag}-windows-amd64.zip',
    "macos-arm64": 'jennifer-{tag}-darwin-arm64.tar.gz',
    "macos-amd64": 'jennifer-{tag}-darwin-amd64.tar.gz',
    "linux-amd64": 'jennifer-{tag}-linux-amd64.tar.gz',
    "linux-arm64": 'jennifer-{tag}-linux-arm64.tar.gz',
    "deb-amd64": 'jennifer_{tag}_amd64.deb',
    "deb-arm64": 'jennifer_{tag}_arm64.deb'
};

# The newest tag, from the API. "" on any failure - a dead link is worse than a
# second click, so nothing here is allowed to throw.
func fetchTag() {
    def headers as map of string to string init {
        "Accept": "application/vnd.github+json",
        "User-Agent": "jennifer-website"
    };
    try {
        def resp as http.Response init http.requestWith(
            "GET",
            API,
            $headers,
            "",
            LOOKUP_TIMEOUT_MS,
            LOOKUP_MAX_BYTES);
        if ($resp.status != 200) {
            return "";
        }
        def body as json.Value init json.decode($resp.body);
        if (not json.has($body, "/tag_name")) {
            return "";
        }
        return json.asString($body, "/tag_name");
    } catch (e) {
        return "";
    }
}

# The cache is file-backed rather than in-process on purpose: a kv handle does
# not cross a module boundary, and the workers are spawned copies. A file in the
# temp directory is shared by all of them - and by the next start-up.
func cacheFile() {
    return path.join(os.tempDir(), CACHE_FILE);
}

# The cached tag, refreshed when it has expired. A cache that cannot be opened
# (a read-only temp directory) is not an error: the lookup just happens again.
func latestTag() {
    def cached as string init "";
    try {
        def store as kv.Store init kv.openFile(cacheFile());
        if (kv.has($store, CACHE_KEY)) {
            $cached = kv.get($store, CACHE_KEY);
        }
    } catch (e) {
        $cached = "";
    }
    if ($cached != "") {
        return $cached;
    }

    def tag as string init fetchTag();
    if ($tag != "") {
        try {
            def store as kv.Store init kv.openFile(cacheFile());
            kv.set($store, CACHE_KEY, $tag, TAG_TTL_SECONDS);
        } catch (e) {
            # an uncacheable answer is still a correct one
            $tag = $tag;
        }
    }
    return $tag;
}

/**
 * Whether an alias names a known download.
 * @param alias {string} the name after /download/
 * @return {bool} true when the alias resolves to an asset
 */
export func known(alias as string) {
    return maps.has(ASSETS, $alias);
}

/**
 * The URL of an alias's asset within one release. Pure: no network, no cache -
 * which is what makes the naming testable without a live GitHub.
 * @param tag {string} the release tag, e.g. "0.25.0"
 * @param alias {string} the name after /download/
 * @return {string} an absolute URL, or "" when the tag or the alias is unknown
 */
export func assetUrl(tag as string, alias as string) {
    if ($tag == "" or not maps.has(ASSETS, $alias)) {
        return "";
    }
    return DOWNLOAD + $tag + "/" + strings.replace(ASSETS[$alias], '{tag}', $tag);
}

/**
 * Where /download/<alias> should send a visitor. An unknown alias never reaches
 * the network: it is already going to the releases page.
 * @param alias {string} the name after /download/, or "" for the release itself
 * @return {string} an absolute URL; the releases page when the tag is unknown
 */
export func target(alias as string) {
    if (not maps.has(ASSETS, $alias)) {
        return RELEASES;
    }
    def url as string init assetUrl(latestTag(), $alias);
    if ($url == "") {
        return RELEASES;
    }
    return $url;
}

/**
 * The aliases this site answers, for the start-up banner.
 * @return {int} how many download aliases resolve to an asset
 */
export func count() {
    return len(ASSETS);
}
