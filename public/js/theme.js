/* SPDX-License-Identifier: LGPL-3.0-only
 * SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
 *
 * theme.js - applies a stored color mode before the first paint.
 *
 * This is the only blocking script on the page, and it is a dozen lines:
 * without it a reader who chose light would get a frame of dark first. The
 * mode is light, dark, or the system's, which is no entry in the storage and
 * no data-theme: the stylesheet follows the system preference on its own. The
 * key is the one the Grimoire books and the registry use. It also marks the
 * document as scripted, which is what reveals the mode switch - the site is
 * complete without either.
 */
(function () {
  "use strict";

  var root = document.documentElement;
  root.classList.add("js");

  try {
    var mode = window.localStorage.getItem("grimoire-mode");
    if (mode === "light" || mode === "dark") {
      root.setAttribute("data-theme", mode);
    }
  } catch (e) {
    /* a blocked storage leaves the system's mode */
  }
}());
