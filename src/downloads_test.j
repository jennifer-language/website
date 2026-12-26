# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * White-box tests for `downloads.j`, run by `jennifer test src/downloads_test.j`.
 *
 * The matching is what can silently rot: an asset gains a suffix, a `.sha256`
 * shadows the file it belongs to, an architecture is picked by the wrong
 * substring. So the rules run against a recorded release - the real asset list
 * of 0.25.0, names verbatim - with no network in sight.
 * @module downloads_test
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use testing;
use kv;

# A trimmed copy of what /releases?per_page=1 answered for 0.25.0, plus the
# .vsix releases carry since 0.31.0, keeping the decoys: every archive has a
# .sha256 beside it, there are two Windows zips and two PDFs, and the OpenWRT
# feed Makefile rides along with the .ipk packages.
func release() {
    def names as list of string init [
        "coverage-summary.txt",
        "jennifer-0.25.0-darwin-amd64-UNSUPPORTED.tar.gz",
        "jennifer-0.25.0-darwin-amd64-UNSUPPORTED.tar.gz.sha256",
        "jennifer-0.25.0-darwin-arm64-UNSUPPORTED.tar.gz",
        "jennifer-0.25.0-linux-amd64.tar.gz",
        "jennifer-0.25.0-linux-amd64.tar.gz.sha256",
        "jennifer-0.25.0-linux-386.tar.gz",
        "jennifer-0.25.0-linux-arm64.tar.gz",
        "jennifer-0.25.0-linux-armv6.tar.gz",
        "jennifer-0.25.0-linux-armv7.tar.gz",
        "jennifer-0.25.0-linux-armv7.tar.gz.sha256",
        "jennifer-0.25.0-linux-riscv64.tar.gz",
        "jennifer-0.25.0-setup.exe",
        "jennifer-0.25.0-setup.exe.sha256",
        "jennifer-0.25.0-windows-386-UNSUPPORTED.zip",
        "jennifer-0.25.0-windows-amd64-UNSUPPORTED.zip",
        "jennifer-manual.pdf",
        "jennifer-module-api.pdf",
        "jennifer-vscode-0.25.0.vsix",
        "jennifer-vscode-0.25.0.vsix.sha256",
        "jennifer_0.25.0_aarch64_generic.ipk",
        "jennifer_0.25.0_aarch64_generic.ipk.sha256",
        "jennifer_0.25.0_amd64.deb",
        "jennifer_0.25.0_arm64.deb",
        "jennifer_0.25.0_x86_64.ipk",
        "jennifer_0.25.0_x86_64.ipk.sha256",
        "openwrt-Makefile",
        "PKGBUILD-bin"
    ];
    def assets as json.Value init json.list();
    for (def name in $names) {
        def asset as json.Value init json.map();
        $asset = json.set($asset, "/name", $name);
        $asset = json.set(
            $asset,
            "/browser_download_url",
            "https://example.test/download/0.25.0/" + $name);
        $assets = json.append($assets, "", $asset);
    }
    def rel as json.Value init json.map();
    return json.set($rel, "/assets", $assets);
}

func picked(alias as string) {
    def url as string init assetIn(release(), $alias);
    if ($url == "") {
        return "";
    }
    return $url[len("https://example.test/download/0.25.0/")..];
}

func testEachAliasPicksItsOwnAsset() {
    testing.assertEqual(picked("windows-setup"), "jennifer-0.25.0-setup.exe");
    testing.assertEqual(picked("windows-zip"), "jennifer-0.25.0-windows-amd64-UNSUPPORTED.zip");
    testing.assertEqual(picked("macos-arm64"), "jennifer-0.25.0-darwin-arm64-UNSUPPORTED.tar.gz");
    testing.assertEqual(picked("macos-amd64"), "jennifer-0.25.0-darwin-amd64-UNSUPPORTED.tar.gz");
    testing.assertEqual(picked("linux-amd64"), "jennifer-0.25.0-linux-amd64.tar.gz");
    testing.assertEqual(picked("linux-arm64"), "jennifer-0.25.0-linux-arm64.tar.gz");
    testing.assertEqual(picked("linux-armv7"), "jennifer-0.25.0-linux-armv7.tar.gz");
    testing.assertEqual(picked("linux-armv6"), "jennifer-0.25.0-linux-armv6.tar.gz");
    testing.assertEqual(picked("linux-386"), "jennifer-0.25.0-linux-386.tar.gz");
    testing.assertEqual(picked("linux-riscv64"), "jennifer-0.25.0-linux-riscv64.tar.gz");
    testing.assertEqual(picked("deb-amd64"), "jennifer_0.25.0_amd64.deb");
    testing.assertEqual(picked("deb-arm64"), "jennifer_0.25.0_arm64.deb");
    testing.assertEqual(picked("openwrt-x86_64"), "jennifer_0.25.0_x86_64.ipk");
    testing.assertEqual(picked("openwrt-aarch64"), "jennifer_0.25.0_aarch64_generic.ipk");
    testing.assertEqual(picked("vscode"), "jennifer-vscode-0.25.0.vsix");
    testing.assertEqual(picked("manual"), "jennifer-manual.pdf");
}

# The checksum beside a file matches the same suffix rule as the file itself.
func testChecksumsAreNeverOffered() {
    for (def alias in ASSETS) {
        testing.assertFalse(strings.endsWith(picked($alias), ".sha256"));
    }
}

# An alias that resolves to nothing is not a broken link: it is the releases page.
func testEveryAliasResolvesInThisRelease() {
    for (def alias in ASSETS) {
        testing.assertNotEqual(picked($alias), "");
    }
}

func testUnknownAliasResolvesToNothingAndLandsOnTheReleasesPage() {
    testing.assertEqual(assetIn(release(), "nonsense"), "");
    testing.assertEqual(target(kv.open(), "nonsense"), RELEASES);
    testing.assertEqual(target(kv.open(), ""), RELEASES);
}
