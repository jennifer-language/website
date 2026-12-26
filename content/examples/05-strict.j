# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * Strictness as a feature: an exhaustively matched sum type, and a missing
 * map key that raises instead of handing back a silent null.
 * @module strict
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use io;
use maps;
use convert;

# An enum is a real sum type: a value is exactly one variant, and match must
# cover every one of them or say else.
def enum Reply {
    Ok{body as string},
    Failed{code as int},
    Silence
};

func describe(r as Reply) {
    match ($r) {
        when Ok(o) { return "ok: " + $o.body; }
        when Failed(f) { return "failed with " + convert.toString($f.code); }
        when Silence { return "no answer at all"; }
    }
}

def replies as list of Reply init [Reply.Ok{body: "pong"}, Reply.Failed{code: 503}, Reply.Silence];

for (def r in $replies) {
    io.printf("%s\n", describe($r));
}

# Strict at the boundary: a missing key raises instead of handing back a
# silent null. Test for it, or catch it - never guess.
def limits as map of string to int init {"rps": 50};
if (maps.has($limits, "rps")) {
    io.printf("rps = %d\n", $limits["rps"]);
}

try {
    io.printf("burst = %d\n", $limits["burst"]);
} catch (e) {
    io.printf("caught: %s\n", $e.message);
}
