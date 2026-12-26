# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * SQL you cannot inject: a functional query builder whose identifiers are
 * allow-listed and whose values bind through placeholders.
 * @module sql
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use io;
import "orm.j" as orm;

# Declare the mapping once - no reflection, no magic. The dialect decides how
# placeholders are spelled.
def decks as orm.Schema init orm.schema("decks", "id", orm.Dialect.Postgres);
$decks = orm.column($decks, "id", orm.ColumnKind.Int);
$decks = orm.column($decks, "name", orm.ColumnKind.String);
$decks = orm.column($decks, "downloads", orm.ColumnKind.Int);

# Every builder step returns a fresh query; nothing mutates behind your back.
def q as orm.Query init orm.from($decks);
$q = orm.where($q, "downloads", ">=", "1000");
$q = orm.orderBy($q, "downloads", "desc");
$q = orm.limit($q, 10);

# Identifiers and operators are allow-listed, values bind through placeholders:
# a hand-built literal cannot inject.
def rendered as orm.Rendered init orm.toSql($q);
io.printf("%s\n", $rendered.sql);
io.printf("%d value bound, 0 strings concatenated\n", len($rendered.params));
