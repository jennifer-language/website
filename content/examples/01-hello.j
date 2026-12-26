# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * A first Jennifer program: bare declarations, the `$` sigil on every use,
 * string interpolation and a range loop.
 * @module hello
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use io;
use strings;

# Nothing auto-loads: each library is asked for by name.
# Declarations are bare; every use of a variable carries $.
def const GREETING as string init "hello";
def name as string init "world";

func shout(word as string) {
    return strings.upper($word) + "!";
}

io.printf("%s, %s\n", GREETING, $name);

# Cooked strings interpolate; raw '...' strings never do.
def loud as string init shout($name);
for (def i in 1..4) {
    io.printf("{$i}: {$loud}\n");
}
