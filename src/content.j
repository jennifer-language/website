# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * Load the website's content into one json.Value tree.
 *
 * Everything the templates render comes from `content/site.json` plus the real
 * `.j` programs in `content/examples`. Each example is read from disk,
 * highlighted by the Jennifer highlighter, and paired with the output it
 * actually produced when it was run.
 * @module content
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */

use fs;
use json;
use path;
use strings;
use convert;
use meta;

import "@jennifer/themes/highlight.j" as highlight;

func examplesDir(root as string) {
    return path.join($root, "content", "examples");
}

# Every .j file in this repository carries the project's SPDX / pragma header
# and a module docblock. Both are noise in a fifteen-line sample, so they are
# dropped on the way to the page; the file on disk keeps them, and the sample's
# caption names the file they came from.
func stripHeader(src as string) {
    def lines as list of string init strings.split($src, "\n");
    def n as int init len($lines);
    def i as int init 0;
    while ($i < $n and
        (strings.startsWith($lines[$i], "#!") or strings.startsWith($lines[$i], "# SPDX") or
        strings.startsWith($lines[$i], "# pragma-jennifer"))) {
        $i = $i + 1;
    }
    while ($i < $n and strings.trim($lines[$i]) == "") {
        $i = $i + 1;
    }
    # the module docblock, if the file opens with one
    if ($i < $n and strings.startsWith(strings.trim($lines[$i]), "/**")) {
        while ($i < $n and not strings.endsWith(strings.trim($lines[$i]), "*/")) {
            $i = $i + 1;
        }
        $i = $i + 1;
    }
    if ($i > $n) {
        $i = $n;
    }
    while ($i < $n and strings.trim($lines[$i]) == "") {
        $i = $i + 1;
    }
    return strings.join($lines[$i..$n], "\n");
}

# The line-number column beside the backdrop's code.
func gutter(lines as int) {
    def out as list of string init [];
    for (def i in 1..$lines + 1) {
        def n as string init convert.toString($i);
        if ($i < 10) {
            $n = "0" + $n;
        }
        $out[] = $n;
    }
    return strings.join($out, "\n");
}

# The captured output beside an example, if one was recorded.
func outputFor(root as string, file as string) {
    def name as string init path.stem($file) + ".out";
    def full as string init path.join(examplesDir($root), $name);
    if (fs.isFile($full)) {
        return fs.readString($full);
    }
    return "";
}

/**
 * Read content/site.json and fold the code samples into it.
 * @param root {string} the project root directory
 * @return {json.Value} the data tree every template renders against
 */
export func load(root as string) as json.Value {
    def raw as string init fs.readString(path.join($root, "content", "site.json"));
    def data as json.Value init json.decode($raw);

    def n as int init json.length($data, "/examples");
    $data = json.set($data, "/examplesCount", convert.toString($n));
    for (def i in 0..$n) {
        def at as string init "/examples/" + convert.toString($i);
        def file as string init json.asString($data, $at + "/file");
        def src as string init stripHeader(fs.readString(path.join(examplesDir($root), $file)));

        $data = json.set($data, $at + "/code", highlight.toHtml($src, "jennifer"));
        $data = json.set(
            $data,
            $at + "/lines",
            convert.toString(len(strings.split(strings.trimRight($src), "\n"))));
        $data = json.set($data, $at + "/output", outputFor($root, $file));
        $data = json.set($data, $at + "/index", convert.toString($i + 1));
    }

    # The tilted editor behind every page. A real program, highlighted by the
    # same pass as the samples - lean in and you are reading Jennifer.
    def backdropPath as string init path.join($root, "content", "backdrop.j");
    def backdrop as string init stripHeader(fs.readString($backdropPath));
    $data = json.set($data, "/backdrop", json.map());
    $data = json.set($data, "/backdrop/code", highlight.toHtml($backdrop, "jennifer"));
    $data = json.set(
        $data,
        "/backdrop/gutter",
        gutter(len(strings.split(strings.trimRight($backdrop), "\n"))));

    # The 404 page shows a snippet too, so it goes through the same highlighter.
    $data = json.set(
        $data,
        "/notFound/highlighted",
        highlight.toHtml(json.asString($data, "/notFound/snippet"), "jennifer"));

    # The colophon names the engine that is actually serving the page.
    $data = json.set($data, "/site/engine", meta.VERSION);
    return $data;
}

# An internal link moves onto the language base; an external one is left alone.
func localizeHref(href as string, base as string) {
    if (strings.startsWith($href, "/") and not strings.startsWith($href, "//")) {
        return $base + $href;
    }
    return $href;
}

# Every `href` in a list of link objects at `at`.
func localizeItems(data as json.Value, at as string, base as string) {
    def out as json.Value init $data;
    def n as int init json.length($out, $at);
    for (def i in 0..$n) {
        def p as string init $at + "/" + convert.toString($i) + "/href";
        if (json.has($out, $p)) {
            $out = json.set($out, $p, localizeHref(json.asString($out, $p), $base));
        }
    }
    return $out;
}

/**
 * Move every internal link in the tree onto a language base, so content/site.json
 * can keep writing them language-free ("/install", not "/en/install").
 * @param data {json.Value} the loaded content tree
 * @param base {string} the language base, e.g. "/en"
 * @return {json.Value} the tree with its internal links rewritten
 */
export func localize(data as json.Value, base as string) as json.Value {
    def out as json.Value init $data;
    $out = localizeItems($out, "/nav", $base);
    $out = localizeItems($out, "/ecosystem/items", $base);
    $out = localizeItems($out, "/install/next", $base);

    def columns as int init json.length($out, "/footer/columns");
    for (def i in 0..$columns) {
        def at as string init "/footer/columns/" + convert.toString($i) + "/items";
        $out = localizeItems($out, $at, $base);
    }

    def singles as list of string init [
        "/hero/primary/href",
        "/hero/secondary/href",
        "/closer/primary/href",
        "/closer/secondary/href",
        "/notFound/primary/href",
        "/notFound/secondary/href",
        "/stances/href",
        "/stability/href"
    ];
    for (def p in $singles) {
        if (json.has($out, $p)) {
            $out = json.set($out, $p, localizeHref(json.asString($out, $p), $base));
        }
    }
    return $out;
}

/**
 * The subset of examples marked for the front page.
 * @param data {json.Value} the loaded content tree
 * @return {json.Value} a json list of example nodes
 */
export func homeExamples(data as json.Value) as json.Value {
    def out as json.Value init json.list();
    def n as int init json.length($data, "/examples");
    for (def i in 0..$n) {
        def at as string init "/examples/" + convert.toString($i);
        if (json.asBool($data, $at + "/home")) {
            $out = json.append($out, "", json.get($data, $at));
        }
    }
    return $out;
}
