# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * White-box tests for `redirects.j`, run by `jennifer test src/redirects_test.j`.
 *
 * The map is generated from the manual's tree, so what is worth asserting is not
 * any single line of it but the four shapes a request can take - a listed page,
 * a bare directory, a page added after the snapshot, and a path that is this
 * site's own - plus the one mistake a hand-edit could introduce: a target that
 * points back here and loops.
 * @module redirects_test
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use testing;

func testListedPageMoves() {
    testing.assertEqual(
        target("/libraries/json.html"),
        "https://docs.jennifer-lang.dev/libraries/json.html");
    testing.assertEqual(
        target("/design-stances.html"),
        "https://docs.jennifer-lang.dev/design-stances.html");
}

# `normalize` in server.j drops the trailing slash before this is asked, so
# "/modules/" and "/modules" arrive the same and both want the index page.
func testDirectoryGoesToItsIndex() {
    testing.assertEqual(target("/modules"), "https://docs.jennifer-lang.dev/modules/index.html");
    testing.assertEqual(
        target("/user-guide"),
        "https://docs.jennifer-lang.dev/user-guide/index.html");
}

# `/index.html` is this domain's root document, so it belongs to the site rather
# than to the manual that used to be served here - server.j sends it to `/`.
func testTheRootDocumentIsNotTheManuals() {
    testing.assertEqual(target("/index.html"), "");
}

# A page the manual grows after this snapshot is still the manual's.
func testUnlistedPageUnderADocRootStillMoves() {
    testing.assertEqual(
        target("/libraries/brandnew.html"),
        "https://docs.jennifer-lang.dev/libraries/brandnew.html");
}

func testThisSitesOwnPathsAreNotTheManual() {
    testing.assertEqual(target("/"), "");
    testing.assertEqual(target("/en"), "");
    testing.assertEqual(target("/en/install"), "");
    testing.assertEqual(target("/css/site.css"), "");
    testing.assertEqual(target("/nope"), "");
}

# A target that fell back to this host would 301 to itself: a loop the browser
# gives up on, and the one failure a careless edit to the map could cause.
func testEveryTargetLeavesThisSite() {
    for (def old in DOCS) {
        testing.assertTrue(strings.startsWith(target($old), DOCS_HOST + "/"));
        testing.assertTrue(strings.startsWith($old, "/"));
    }
}
