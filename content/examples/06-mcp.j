# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * A Model Context Protocol tool an AI host can call: one plain method,
 * registered on a server and served over stdio.
 * @module mcp
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use json;
import "mcp.j" as mcp;

# A tool an AI host (Claude, an IDE, an agent runtime) can call over MCP.
# It is a plain method - the protocol plumbing is the module's problem.
func deckInfo(args as json.Value) {
    def out as json.Value init json.map();
    $out = json.set($out, "/deck", json.asString($args, "/name"));
    $out = json.set($out, "/registry", "registry.jennifer-lang.dev");
    return $out;
}

def schema as json.Value init mcp.property(
    mcp.schema(),
    "name",
    "string",
    "the deck to look up",
    true);

def server as mcp.Server init mcp.server("deck-lookup", "1.0.0");
$server = mcp.addTool($server, "deckInfo", "Look up a Jennifer deck", $schema, deckInfo);

# Only registered handlers can run: the router is an allow-list.
mcp.serveStdio($server);
