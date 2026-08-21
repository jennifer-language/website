# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <jennifer@mplx.dev>
# pragma-jennifer-version: >=0.25.0

/**
 * White-box tests for `downloads.j`, run by `jennifer test src/downloads_test.j`.
 *
 * The half that matters offline is the naming: an alias plus a tag has to
 * produce the exact filename the release workflow uploads, because a typo here
 * is a 404 nobody notices until someone clicks. Resolving the newest tag needs
 * GitHub, so it is not tested here - what is tested is that every path which
 * cannot resolve one still lands on the releases page rather than nowhere.
 * @module downloads_test
 * @author mplx <jennifer@mplx.dev>
 * @license LGPL-3.0-only
 */
use testing;

# The names the release workflow uploads (.github/workflows/release.yml):
# jennifer-<tag>-<os>-<arch>.tar.gz / .zip, jennifer-<tag>-setup.exe, and
# jennifer_<tag>_<arch>.deb from scripts/build-deb.sh.
func testAssetNamesMatchTheReleaseWorkflow() {
    def base as string init "https://github.com/jennifer-language/jennifer" +
        "/releases/download/0.25.0/";
    testing.assertEqual(assetUrl("0.25.0", "windows-setup"), $base + "jennifer-0.25.0-setup.exe");
    testing.assertEqual(
        assetUrl("0.25.0", "windows-zip"),
        $base + "jennifer-0.25.0-windows-amd64.zip");
    testing.assertEqual(
        assetUrl("0.25.0", "linux-amd64"),
        $base + "jennifer-0.25.0-linux-amd64.tar.gz");
    testing.assertEqual(
        assetUrl("0.25.0", "macos-arm64"),
        $base + "jennifer-0.25.0-darwin-arm64.tar.gz");
    testing.assertEqual(assetUrl("0.25.0", "deb-amd64"), $base + "jennifer_0.25.0_amd64.deb");
}

# Every alias has to render a filename - a `{tag}` left in one would be a link
# to a file that cannot exist.
func testEveryAliasFillsItsTagIn() {
    for (def alias in ASSETS) {
        def url as string init assetUrl("1.2.3", $alias);
        testing.assertTrue(strings.startsWith($url, DOWNLOAD + "1.2.3/"));
        testing.assertFalse(strings.contains($url, '{tag}'));
        testing.assertTrue(strings.contains($url, "1.2.3"));
    }
}

func testUnknownAliasOrTagResolvesToNothing() {
    testing.assertEqual(assetUrl("0.25.0", "nonsense"), "");
    testing.assertEqual(assetUrl("", "windows-setup"), "");
}

# An alias nobody published, and the bare /download path, go to the releases
# page - and do it without asking GitHub anything.
func testUnknownAliasGoesToTheReleasesPage() {
    testing.assertEqual(target("nonsense"), RELEASES);
    testing.assertEqual(target(""), RELEASES);
}
