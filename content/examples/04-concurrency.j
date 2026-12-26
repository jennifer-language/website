# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * Concurrency without shared memory: `spawn` copies its scope, `task` collects
 * the results, and a `channel` streams values between workers.
 * @module concurrency
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use io;
use task;
use channel;

func square(n as int) {
    return $n * $n;
}

# spawn deep-copies its scope at launch, so there is no
# shared memory to race on - and no lock to forget.
def jobs as list of task of int init [];
for (def i in 1..5) {
    def job as task of int init spawn {
        return square($i);
    };
    $jobs[] = $job;
}

def total as int init 0;
for (def t in $jobs) {
    $total = $total + task.wait($t);
}
io.printf("1..4 squared sums to %d\n", $total);

# Channels stream values; each one is copied on send.
def ch as channel of string init channel.make(0);
def worker as task of int init spawn {
    channel.send($ch, "finished");
    channel.close($ch);
    return 0;
};
io.printf("the worker says: %s\n", channel.recv($ch));
task.wait($worker);
