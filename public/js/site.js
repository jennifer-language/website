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

  /* --------------------------------------------------------- theme switch */

  /* The switch is a two-state toggle, light or dark. The system preference is
     the default only until someone chooses; from then on the cookie decides,
     on this visit and the next. */
  var switches = Array.prototype.slice.call(
    document.querySelectorAll("[data-theme-switch]"));

  function chosenTheme() {
    var match = document.cookie.match(/(?:^|;\s*)jennifer-theme=(light|dark)/);
    return match ? match[1] : "";
  }

  function systemTheme() {
    return window.matchMedia &&
      window.matchMedia("(prefers-color-scheme: light)").matches ? "light" : "dark";
  }

  function currentTheme() {
    return root.getAttribute("data-theme") || chosenTheme() || systemTheme();
  }

  function remember(theme) {
    var secure = window.location.protocol === "https:" ? "; Secure" : "";
    document.cookie = "jennifer-theme=" + theme +
      "; path=/; max-age=31536000; SameSite=Lax" + secure;
  }

  function showTheme(theme) {
    switches.forEach(function (button) {
      button.setAttribute("data-mode", theme);
      button.setAttribute("aria-pressed", theme === "dark" ? "true" : "false");
      button.setAttribute("aria-label",
        "Color theme: " + theme + ". Activate for " +
        (theme === "dark" ? "light" : "dark") + ".");
      var label = button.querySelector(".themeswitch-label");
      if (label) {
        label.textContent = theme;
      }
    });
  }

  function applyTheme(theme) {
    root.setAttribute("data-theme", theme);
    remember(theme);
    showTheme(theme);
  }

  switches.forEach(function (button) {
    button.addEventListener("click", function () {
      applyTheme(currentTheme() === "dark" ? "light" : "dark");
    });
  });

  /* theme.js already applied any stored choice before the first paint; all
     that is left here is to make the switch say where it stands. */
  if (switches.length) {
    showTheme(currentTheme());
  }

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
