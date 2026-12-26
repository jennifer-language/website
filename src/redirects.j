# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * Where the documentation used to live.
 *
 * The manual was served from this domain before it moved to
 * `docs.jennifer-lang.dev`, and the internet still holds links to every page of
 * it - in READMEs, in issues, in search results, in JENNIFER.md copies dropped
 * into projects. Left alone each one lands on this site's 404.
 *
 * So every path the old site published is listed below and answered with a
 * **301**, which is the one status that tells a search engine to carry the old
 * page's standing over to the new address rather than to keep coming back here.
 * The map is old path -> path on the docs host: a page that was later renamed
 * can be pointed somewhere else by editing its line, which is the reason for
 * spelling all of them out instead of rewriting the host blindly.
 *
 * `DOC_ROOTS` then catches whatever the manual grows after this snapshot, so a
 * page added upstream tomorrow is not a 404 here until someone regenerates the
 * list.
 * @module redirects
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use strings;
use maps;

/** The host the manual moved to. */
export def const DOCS_HOST as string init "https://docs.jennifer-lang.dev";

# Old path -> path on the docs host. Generated from the manual's own tree
# (docs/**/*.md -> .html); regenerate when the manual gains or loses pages.
def const DOCS as map of string to string init {
    # the manual's own front matter
    "/design-stances.html": "/design-stances.html",
    "/glossary.html": "/glossary.html",
    "/horizon.html": "/horizon.html",
    "/introduction.html": "/introduction.html",
    "/milestones.html": "/milestones.html",

    # one page per built-in library
    "/libraries/archive.html": "/libraries/archive.html",
    "/libraries/asn1.html": "/libraries/asn1.html",
    "/libraries/binary.html": "/libraries/binary.html",
    "/libraries/channel.html": "/libraries/channel.html",
    "/libraries/cheatsheet.html": "/libraries/cheatsheet.html",
    "/libraries/compress.html": "/libraries/compress.html",
    "/libraries/convert.html": "/libraries/convert.html",
    "/libraries/crc.html": "/libraries/crc.html",
    "/libraries/crypto.html": "/libraries/crypto.html",
    "/libraries/encoding.html": "/libraries/encoding.html",
    "/libraries/fs.html": "/libraries/fs.html",
    "/libraries/gpio.html": "/libraries/gpio.html",
    "/libraries/hash.html": "/libraries/hash.html",
    "/libraries/httpd.html": "/libraries/httpd.html",
    "/libraries/i2c.html": "/libraries/i2c.html",
    "/libraries/index.html": "/libraries/index.html",
    "/libraries/intl.html": "/libraries/intl.html",
    "/libraries/io.html": "/libraries/io.html",
    "/libraries/json.html": "/libraries/json.html",
    "/libraries/kv.html": "/libraries/kv.html",
    "/libraries/linalg.html": "/libraries/linalg.html",
    "/libraries/lists.html": "/libraries/lists.html",
    "/libraries/maps.html": "/libraries/maps.html",
    "/libraries/math.html": "/libraries/math.html",
    "/libraries/meta.html": "/libraries/meta.html",
    "/libraries/ml.html": "/libraries/ml.html",
    "/libraries/net.html": "/libraries/net.html",
    "/libraries/os.html": "/libraries/os.html",
    "/libraries/path.html": "/libraries/path.html",
    "/libraries/regex.html": "/libraries/regex.html",
    "/libraries/serial.html": "/libraries/serial.html",
    "/libraries/spi.html": "/libraries/spi.html",
    "/libraries/sql.html": "/libraries/sql.html",
    "/libraries/stats.html": "/libraries/stats.html",
    "/libraries/strings.html": "/libraries/strings.html",
    "/libraries/task.html": "/libraries/task.html",
    "/libraries/term.html": "/libraries/term.html",
    "/libraries/testing.html": "/libraries/testing.html",
    "/libraries/time.html": "/libraries/time.html",
    "/libraries/toml.html": "/libraries/toml.html",
    "/libraries/uuid.html": "/libraries/uuid.html",
    "/libraries/xml.html": "/libraries/xml.html",
    "/libraries/yaml.html": "/libraries/yaml.html",

    # one page per shipped module
    "/modules/acme.html": "/modules/acme.html",
    "/modules/amqp.html": "/modules/amqp.html",
    "/modules/ansi.html": "/modules/ansi.html",
    "/modules/args.html": "/modules/args.html",
    "/modules/barcode.html": "/modules/barcode.html",
    "/modules/bloom.html": "/modules/bloom.html",
    "/modules/cron.html": "/modules/cron.html",
    "/modules/csv.html": "/modules/csv.html",
    "/modules/discord.html": "/modules/discord.html",
    "/modules/docblock.html": "/modules/docblock.html",
    "/modules/dot.html": "/modules/dot.html",
    "/modules/dotenv.html": "/modules/dotenv.html",
    "/modules/feed.html": "/modules/feed.html",
    "/modules/flatdb.html": "/modules/flatdb.html",
    "/modules/font.html": "/modules/font.html",
    "/modules/gotify.html": "/modules/gotify.html",
    "/modules/gpio.html": "/modules/gpio.html",
    "/modules/graphql.html": "/modules/graphql.html",
    "/modules/html.html": "/modules/html.html",
    "/modules/http.html": "/modules/http.html",
    "/modules/ical.html": "/modules/ical.html",
    "/modules/idna.html": "/modules/idna.html",
    "/modules/imap.html": "/modules/imap.html",
    "/modules/index.html": "/modules/index.html",
    "/modules/influxdb.html": "/modules/influxdb.html",
    "/modules/ipnet.html": "/modules/ipnet.html",
    "/modules/jsonl.html": "/modules/jsonl.html",
    "/modules/jsonrpc.html": "/modules/jsonrpc.html",
    "/modules/jwt.html": "/modules/jwt.html",
    "/modules/kvstore.html": "/modules/kvstore.html",
    "/modules/label.html": "/modules/label.html",
    "/modules/ldap.html": "/modules/ldap.html",
    "/modules/log.html": "/modules/log.html",
    "/modules/markdown.html": "/modules/markdown.html",
    "/modules/mcp.html": "/modules/mcp.html",
    "/modules/memcache.html": "/modules/memcache.html",
    "/modules/mikrotik.html": "/modules/mikrotik.html",
    "/modules/mime.html": "/modules/mime.html",
    "/modules/mqtt.html": "/modules/mqtt.html",
    "/modules/multipart.html": "/modules/multipart.html",
    "/modules/ntp.html": "/modules/ntp.html",
    "/modules/oauth.html": "/modules/oauth.html",
    "/modules/orm.html": "/modules/orm.html",
    "/modules/password.html": "/modules/password.html",
    "/modules/pdf.html": "/modules/pdf.html",
    "/modules/plot.html": "/modules/plot.html",
    "/modules/pop.html": "/modules/pop.html",
    "/modules/prometheus.html": "/modules/prometheus.html",
    "/modules/ratelimit.html": "/modules/ratelimit.html",
    "/modules/redis.html": "/modules/redis.html",
    "/modules/resque.html": "/modules/resque.html",
    "/modules/rest.html": "/modules/rest.html",
    "/modules/ringbuffer.html": "/modules/ringbuffer.html",
    "/modules/s3.html": "/modules/s3.html",
    "/modules/sasl.html": "/modules/sasl.html",
    "/modules/screen.html": "/modules/screen.html",
    "/modules/semver.html": "/modules/semver.html",
    "/modules/session.html": "/modules/session.html",
    "/modules/slack.html": "/modules/slack.html",
    "/modules/smtp.html": "/modules/smtp.html",
    "/modules/snmp.html": "/modules/snmp.html",
    "/modules/sqlmigrate.html": "/modules/sqlmigrate.html",
    "/modules/statsd.html": "/modules/statsd.html",
    "/modules/telegram.html": "/modules/telegram.html",
    "/modules/tengine.html": "/modules/tengine.html",
    "/modules/totp.html": "/modules/totp.html",
    "/modules/transport.html": "/modules/transport.html",
    "/modules/uri.html": "/modules/uri.html",
    "/modules/validate.html": "/modules/validate.html",
    "/modules/vcard.html": "/modules/vcard.html",
    "/modules/web.html": "/modules/web.html",
    "/modules/webapi.html": "/modules/webapi.html",
    "/modules/webhook.html": "/modules/webhook.html",
    "/modules/websocket.html": "/modules/websocket.html",

    # the user guide
    "/user-guide/best-practices.html": "/user-guide/best-practices.html",
    "/user-guide/concurrency.html": "/user-guide/concurrency.html",
    "/user-guide/control-flow.html": "/user-guide/control-flow.html",
    "/user-guide/examples.html": "/user-guide/examples.html",
    "/user-guide/first-program.html": "/user-guide/first-program.html",
    "/user-guide/imports.html": "/user-guide/imports.html",
    "/user-guide/index.html": "/user-guide/index.html",
    "/user-guide/installing.html": "/user-guide/installing.html",
    "/user-guide/methods.html": "/user-guide/methods.html",
    "/user-guide/performance.html": "/user-guide/performance.html",
    "/user-guide/style-guide.html": "/user-guide/style-guide.html",
    "/user-guide/syntax.html": "/user-guide/syntax.html",
    "/user-guide/tooling.html": "/user-guide/tooling.html",
    "/user-guide/types-and-values.html": "/user-guide/types-and-values.html",

    # interpreter internals
    "/technical/benchmark.html": "/technical/benchmark.html",
    "/technical/cli.html": "/technical/cli.html",
    "/technical/cli_fmt.html": "/technical/cli_fmt.html",
    "/technical/cli_inspect.html": "/technical/cli_inspect.html",
    "/technical/cli_lint.html": "/technical/cli_lint.html",
    "/technical/cli_profile.html": "/technical/cli_profile.html",
    "/technical/cli_repl.html": "/technical/cli_repl.html",
    "/technical/cli_test.html": "/technical/cli_test.html",
    "/technical/design-decisions.html": "/technical/design-decisions.html",
    "/technical/filemap.html": "/technical/filemap.html",
    "/technical/grammar.html": "/technical/grammar.html",
    "/technical/grammar_ebnf.html": "/technical/grammar_ebnf.html",
    "/technical/grammar_peg.html": "/technical/grammar_peg.html",
    "/technical/index.html": "/technical/index.html",
    "/technical/interpreter.html": "/technical/interpreter.html",
    "/technical/lexer.html": "/technical/lexer.html",
    "/technical/preprocessor.html": "/technical/preprocessor.html",
    "/technical/rejected.html": "/technical/rejected.html",
    "/technical/security-model.html": "/technical/security-model.html",
    "/technical/testing.html": "/technical/testing.html",
    "/technical/tinygo.html": "/technical/tinygo.html"
};

# The directories the manual publishes under. A path inside one of them that the
# map above does not name is still the manual's - a page added after this
# snapshot - so it moves with the rest rather than 404ing here.
def const DOC_ROOTS as list of string init [
    "/libraries/",
    "/modules/",
    "/user-guide/",
    "/technical/"
];

# A bare directory URL. `normalize` in server.j has already dropped the trailing
# slash by the time these are looked up, so "/libraries/" and "/libraries" are
# the same key.
#
# `/index.html` is deliberately absent: it was the manual's front page when the
# manual lived here, but it is also the root document of this domain, and that
# is what a bare link to it means now. server.j sends it to `/`.
def const DOC_INDEXES as map of string to string init {
    "/libraries": "/libraries/index.html",
    "/modules": "/modules/index.html",
    "/user-guide": "/user-guide/index.html",
    "/technical": "/technical/index.html"
};

/**
 * The address a documentation path moved to, or "" when the path was never part
 * of the manual and belongs to this site's own 404.
 * @param p {string} the request path, normalized (no trailing slash)
 * @return {string} an absolute URL on the docs host, or "" for "not the manual"
 */
export func target(p as string) as string {
    if (maps.has(DOCS, $p)) {
        return DOCS_HOST + DOCS[$p];
    }
    if (maps.has(DOC_INDEXES, $p)) {
        return DOCS_HOST + DOC_INDEXES[$p];
    }
    for (def root in DOC_ROOTS) {
        if (strings.startsWith($p, $root)) {
            return DOCS_HOST + $p;
        }
    }
    return "";
}

/**
 * How many paths the map names, for the start-up banner.
 * @return {int} the number of documentation paths answered with a 301
 */
export func count() as int {
    return len(DOCS);
}
