/* SPDX-License-Identifier: LGPL-3.0-only
 * SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
 *
 * theme.js - applies a stored color-theme choice before the first paint.
 *
 * This is the only blocking script on the page, and it is a dozen lines:
 * without it a reader who chose light would get a frame of dark first. The
 * choice lives in a cookie, so it survives a revisit; with no cookie the
 * stylesheet follows the system preference on its own. It also marks the
 * document as scripted, which is what reveals the theme switch - the site is
 * complete without either.
 */
(function () {
  "use strict";

  var root = document.documentElement;
  root.classList.add("js");

  var match = document.cookie.match(/(?:^|;\s*)jennifer-theme=(light|dark)/);
  if (match) {
    root.setAttribute("data-theme", match[1]);
  }
}());
