# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <jennifer@mplx.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * A versioned JSON API with `webapi`: authentication, scopes, validation and
 * uniform error envelopes declared per route instead of hand-checked.
 * @module webapi
 * @author mplx <jennifer@mplx.dev>
 * @license LGPL-3.0-only
 */
use json;

import "web.j" as web;
import "webapi.j" as webapi;
import "validate.j" as validate;

# The authenticator turns a bearer token into an identity. How a token is
# checked stays your business - the module never learns.
func verifyToken(token as string) {
    if ($token == "admin-token") {
        return webapi.Identity{ok: true, subject: "u-admin", display: "admin", scopes: ["publish"]};
    }
    def anonymous as webapi.Identity;
    return $anonymous;
}

func showDeck(ctx as web.Context) {
    webapi.sendJson($ctx, 200, json.set(json.map(), "/deck", web.param($ctx, "name")));
}

func publish(ctx as web.Context) {
    def who as webapi.Identity init webapi.identity($api, $ctx);
    def form as map of string to string init webapi.validated($api, $ctx);
    def out as json.Value init json.set(json.map(), "/published", $form["tag"]);
    webapi.sendJson($ctx, 201, json.set($out, "/by", $who.subject));
}

# One shim hands the Api to the guard, which webapi.install makes every route's
# handler: it checks the route's spec, then runs the handler. No closures yet.
func apiGuard(ctx as web.Context) {
    return webapi.guard($api, $ctx);
}

def api as webapi.Api init webapi.new();
$api = webapi.mount($api, 1, "/v1");
$api = webapi.authenticator($api, verifyToken);
$api = webapi.get($api, "/deck/:name", showDeck, webapi.public());
# A route's contract is declarative: who may call it, with which scope, and
# what the body has to satisfy. The guard enforces all three.
def publishing as webapi.Spec init webapi.Spec{
    summary: "publish a deck version",
    auth: webapi.Auth.Bearer,
    scopes: ["publish"],
    rules: {"tag": [validate.required(), validate.maxLen(16)]},
    rateLimit: 30,
    produces: webapi.Produces.Json
};
$api = webapi.post($api, "/publish", publish, $publishing);

def app as web.App init web.new();
$app = webapi.install($api, $app, apiGuard);
web.run($app, "127.0.0.1:8081");
