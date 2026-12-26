# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * Assemble a tengine template set and render one page.
 *
 * Every page is the same base layout with a `main` block filled in by the page
 * template, plus a file of shared partials. A `tengine.Set` is value-semantic,
 * so a page is built by adding the three sources to a fresh set and rendering
 * the base.
 * @module render
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */

use fs;
use path;
use json;

import "tengine.j" as tengine;

func read(root as string, name as string) {
    return fs.readString(path.join($root, "templates", $name));
}

/**
 * Render one page template inside the base layout.
 * @param root {string} the project root directory
 * @param name {string} the page template's name, without the .html suffix
 * @param data {json.Value} the data tree to render against
 * @return {string} the finished HTML document
 */
export func page(root as string, name as string, data as json.Value) as string {
    def set as tengine.Set init tengine.newSet();
    $set = tengine.add($set, "base", read($root, "base.html"));
    $set = tengine.add($set, "partials", read($root, "partials.html"));
    $set = tengine.add($set, $name, read($root, $name + ".html"));
    return tengine.render($set, "base", $data);
}
