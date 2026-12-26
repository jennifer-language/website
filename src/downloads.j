# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * Stable download URLs that follow the newest release.
 *
 * Two things make this more than a link. Release assets carry their version in
 * the filename, so GitHub's `/releases/latest/download/<name>` shortcut cannot
 * be used - the name is not stable. And every release so far is marked a
 * *prerelease*, which is what a 0.x project should do and which makes the
 * `/releases/latest` endpoint answer 404: it only ever reports full releases.
 *
 * So the newest release is read from `/releases?per_page=1`, which reports
 * prereleases too, and each alias picks its asset out of that release's own
 * asset list rather than guessing a filename. A build that gains or loses a
 * suffix - `-UNSUPPORTED`, say - is still found. The answers are cached in a
 * `kv` store the server opens and every worker shares, because a download link
 * must not cost a round trip to a third party on every click,
 * and every failure falls back to the releases page, which a human can always
 * finish the job from.
 * @module downloads
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use strings;
use maps;
use json;
use kv;
use convert;

import "http.j" as http;

/** Where a visitor lands when nothing more specific can be resolved. */
export def const RELEASES as string init "https://github.com/jennifer-language/jennifer/releases";

# per_page=1, not /releases/latest: the latter hides prereleases, and every
# release of a pre-1.0 language is one.
def const API as string init "https://api.github.com/repos/jennifer-language/jennifer" +
    "/releases?per_page=1";

def const CACHE_TTL_SECONDS as int init 1800;
def const LOOKUP_TIMEOUT_MS as int init 4000;
def const LOOKUP_MAX_BYTES as int init 2097152;

/**
 * How an alias recognises its asset among a release's files.
 * @field needle {string} a fragment the name must contain, or "" for any
 * @field suffix {string} how the name must end
 */
def struct Rule {
    needle as string,
    suffix as string
};

# Matched against the names a release actually carries, so a version, an arch
# or an `-UNSUPPORTED` marker in the middle changes nothing.
def const ASSETS as map of string to Rule init {
    "windows-setup": Rule{needle: "", suffix: "-setup.exe"},
    "windows-zip": Rule{needle: "windows-amd64", suffix: ".zip"},
    "macos-arm64": Rule{needle: "darwin-arm64", suffix: ".tar.gz"},
    "macos-amd64": Rule{needle: "darwin-amd64", suffix: ".tar.gz"},
    "linux-amd64": Rule{needle: "linux-amd64", suffix: ".tar.gz"},
    "linux-arm64": Rule{needle: "linux-arm64", suffix: ".tar.gz"},
    "linux-armv7": Rule{needle: "linux-armv7", suffix: ".tar.gz"},
    "linux-armv6": Rule{needle: "linux-armv6", suffix: ".tar.gz"},
    "linux-386": Rule{needle: "linux-386", suffix: ".tar.gz"},
    "linux-riscv64": Rule{needle: "linux-riscv64", suffix: ".tar.gz"},
    "deb-amd64": Rule{needle: "_amd64", suffix: ".deb"},
    "deb-arm64": Rule{needle: "_arm64", suffix: ".deb"},
    "openwrt-x86_64": Rule{needle: "_x86_64", suffix: ".ipk"},
    "openwrt-aarch64": Rule{needle: "_aarch64", suffix: ".ipk"},
    "vscode": Rule{needle: "vscode", suffix: ".vsix"},
    "manual": Rule{needle: "manual", suffix: ".pdf"}
};

/**
 * The download URL an alias points at within one release. Pure: it reads the
 * release GitHub described and picks from it, so the matching is testable
 * against a recorded answer with no network in sight.
 * @param release {json.Value} one release object from the API
 * @param alias {string} the name after /download/
 * @return {string} the asset's URL, or "" when this release has no such asset
 */
export func assetIn(release as json.Value, alias as string) as string {
    if (not maps.has(ASSETS, $alias) or not json.has($release, "/assets")) {
        return "";
    }
    def rule as Rule init ASSETS[$alias];
    def n as int init json.length($release, "/assets");
    for (def i in 0..$n) {
        def at as string init "/assets/" + convert.toString($i);
        def name as string init json.asString($release, $at + "/name");
        # every asset has a .sha256 beside it, and it matches the same rules
        if (not strings.endsWith($name, ".sha256") and strings.endsWith($name, $rule.suffix) and
            ($rule.needle == "" or strings.contains($name, $rule.needle))) {
            return json.asString($release, $at + "/browser_download_url");
        }
    }
    return "";
}

func cached(store as kv.Store, alias as string) {
    try {
        if (kv.has($store, "dl:" + $alias)) {
            return kv.get($store, "dl:" + $alias);
        }
    } catch (e) {
        return "";
    }
    return "";
}

# One lookup fills the whole table: the release that answers for one alias
# answers for all of them.
func refresh(store as kv.Store) {
    def headers as map of string to string init {
        "Accept": "application/vnd.github+json",
        "User-Agent": "jennifer-website"
    };
    def resolved as map of string to string init {};
    try {
        def resp as http.Response init http.send(
            "GET",
            API,
            $headers,
            "",
            http.Options{timeoutMs: LOOKUP_TIMEOUT_MS, maxBytes: LOOKUP_MAX_BYTES});
        if ($resp.status != 200) {
            return $resolved;
        }
        def body as json.Value init json.decode($resp.body);
        if (json.length($body, "") == 0) {
            return $resolved;
        }
        def release as json.Value init json.get($body, "/0");
        for (def alias in ASSETS) {
            def url as string init assetIn($release, $alias);
            if ($url != "") {
                $resolved[$alias] = $url;
            }
        }
    } catch (e) {
        return $resolved;
    }

    try {
        for (def alias in $resolved) {
            kv.set($store, "dl:" + $alias, $resolved[$alias], CACHE_TTL_SECONDS);
        }
    } catch (e) {
        # an uncacheable answer is still a correct one
        $resolved = $resolved;
    }
    return $resolved;
}

/**
 * Where /download/<alias> should send a visitor.
 * @param store {kv.Store} the cache the server opened; shared by every worker
 * @param alias {string} the name after /download/, or "" for the release itself
 * @return {string} an absolute URL; the releases page when nothing resolves
 */
export func target(store as kv.Store, alias as string) as string {
    if (not maps.has(ASSETS, $alias)) {
        return RELEASES;
    }
    def hit as string init cached($store, $alias);
    if ($hit != "") {
        return $hit;
    }
    def resolved as map of string to string init refresh($store);
    if (maps.has($resolved, $alias)) {
        return $resolved[$alias];
    }
    return RELEASES;
}

/**
 * The aliases this site answers, for the start-up banner.
 * @return {int} how many download aliases resolve to an asset
 */
export func count() as int {
    return len(ASSETS);
}
