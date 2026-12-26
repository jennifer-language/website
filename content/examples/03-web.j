# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * A JSON service on the `web` framework: routes bound to plain methods,
 * one middleware, and a captured `:name` parameter.
 * @module web
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use json;
import "web.j" as web;

# Handlers are ordinary methods, handed to the router as
# func values. Each request runs in its own spawned worker.
func showDeck(ctx as web.Context) {
    def out as json.Value init json.map();
    $out = json.set($out, "/deck", web.param($ctx, "name"));
    $out = json.set($out, "/registry", "registry.jennifer-lang.dev");
    web.sendJson($ctx, 200, $out);
}

func health(ctx as web.Context) {
    web.text($ctx, 200, "ok\n");
}

# Middleware returns true to continue to the route handler.
func stamp(ctx as web.Context) {
    web.setHeader($ctx, "X-Powered-By", "jennifer");
    return true;
}

def app as web.App init web.new();
$app = web.before($app, stamp);
$app = web.get($app, "/healthz", health);
$app = web.get($app, "/decks/:name", showDeck);

web.run($app, "127.0.0.1:8080");
