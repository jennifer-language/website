# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <jennifer@mplx.dev>
# pragma-jennifer-version: >=0.25.0

/**
 * Typed structs in a list, a higher-order filter over a `func` value, and
 * JSON out - with no annotations and no reflection.
 * @module data
 * @author mplx <jennifer@mplx.dev>
 * @license LGPL-3.0-only
 */
use io;
use json;
use lists;
use strings;

def struct Deck {
    name as string,
    downloads as int,
    tags as list of string
};

func popular(d as Deck) {
    return $d.downloads >= 1000;
}

def decks as list of Deck init [
    Deck{name: "@jennifer/telemetry", downloads: 4210, tags: ["net", "metrics"]},
    Deck{name: "@acme/labels", downloads: 87, tags: ["print"]},
    Deck{name: "@jennifer/ledger", downloads: 1904, tags: ["finance", "csv"]}
];

# A method's bare name is the func value the filter takes.
def top as list of Deck init lists.filter($decks, popular);

for (def d in $top) {
    io.printf(
        "%s|pad=20 %d|pad=6|group=3|sep=,  %s\n",
        $d.name,
        $d.downloads,
        strings.join($d.tags, ", "));
}

io.printf("%s\n", json.encode($top));
