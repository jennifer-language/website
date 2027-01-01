/* SPDX-License-Identifier: LGPL-3.0-only
 * SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
 *
 * site.js - progressive enhancement, and nothing else. The site is complete
 * without it: copy buttons fall back to selecting the text, and every reveal
 * animation is opt-in behind the `js` class this file adds.
 */
(function () {
  "use strict";

  var root = document.documentElement;
  var reduced = window.matchMedia &&
    window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  /* ---------------------------------------------------------- copy buttons */

  function flash(button, label) {
    var previous = button.textContent;
    button.textContent = label;
    button.classList.add("is-done");
    window.setTimeout(function () {
      button.textContent = previous;
      button.classList.remove("is-done");
    }, 1600);
  }

  function legacyCopy(text) {
    var area = document.createElement("textarea");
    area.value = text;
    area.setAttribute("readonly", "");
    area.style.position = "fixed";
    area.style.opacity = "0";
    document.body.appendChild(area);
    area.select();
    var ok = false;
    try {
      ok = document.execCommand("copy");
    } catch (err) {
      ok = false;
    }
    document.body.removeChild(area);
    return ok;
  }

  document.addEventListener("click", function (event) {
    var button = event.target.closest ? event.target.closest("[data-copy]") : null;
    if (!button) {
      return;
    }
    var text = button.getAttribute("data-copy") || "";
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(function () {
        flash(button, "copied");
      }, function () {
        flash(button, legacyCopy(text) ? "copied" : "select it");
      });
      return;
    }
    flash(button, legacyCopy(text) ? "copied" : "select it");
  });

  /* ---------------------------------------------------------- mode switch */

  /* Light, the system's, or dark, as in the Grimoire books. theme.js applied
     any stored mode before the first paint; `pageshow` applies one chosen on
     another page when the back button brings this one back. */
  var MODE_KEY = "grimoire-mode";
  var modes = Array.prototype.slice.call(document.querySelectorAll("[data-mode]"));

  function storedMode() {
    try {
      var mode = window.localStorage.getItem(MODE_KEY);
      return mode === "light" || mode === "dark" ? mode : "auto";
    } catch (e) {
      return "auto";
    }
  }

  function applyMode(mode) {
    if (mode === "auto") {
      root.removeAttribute("data-theme");
    } else {
      root.setAttribute("data-theme", mode);
    }
    modes.forEach(function (button) {
      button.setAttribute("aria-checked",
        button.getAttribute("data-mode") === mode ? "true" : "false");
    });
  }

  modes.forEach(function (button) {
    button.addEventListener("click", function () {
      var mode = button.getAttribute("data-mode");
      try {
        if (mode === "auto") {
          window.localStorage.removeItem(MODE_KEY);
        } else {
          window.localStorage.setItem(MODE_KEY, mode);
        }
      } catch (e) {
        /* a blocked storage must not break the switch */
      }
      applyMode(mode);
    });
  });

  applyMode(storedMode());
  window.addEventListener("pageshow", function () {
    applyMode(storedMode());
  });

  /* -------------------------------------------------------- reveal on scroll */

  var reveals = Array.prototype.slice.call(document.querySelectorAll(".reveal"));

  function showAll() {
    reveals.forEach(function (el) {
      el.classList.add("is-in");
    });
  }

  if (reduced || !("IntersectionObserver" in window) || reveals.length === 0) {
    showAll();
    return;
  }

  /* Only now does the CSS start hiding anything, so a failure above can never
     leave the page blank. A timer backs the observer up regardless. */
  root.classList.add("anim");
  window.setTimeout(showAll, 4000);

  var observer = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (entry.isIntersecting) {
        entry.target.classList.add("is-in");
        observer.unobserve(entry.target);
      }
    });
  }, { rootMargin: "0px 0px -8% 0px", threshold: 0.05 });

  reveals.forEach(function (el, i) {
    el.style.transitionDelay = (Math.min(i % 6, 5) * 55) + "ms";
    observer.observe(el);
  });
}());
