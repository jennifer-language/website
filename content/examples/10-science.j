# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * Numerical work without a second language: fit a line by solving the normal
 * equations with `linalg`, then check it against `stats` - two built-in
 * libraries reaching the same answer by different routes.
 * @module science
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use io;
use linalg;
use stats;

# Eight builds: modules touched, and the seconds each one took.
def modules as list of float init [18.0, 15.0, 24.0, 19.0, 16.0, 22.0, 17.0, 21.0];
def seconds as list of float init [10.2, 9.8, 11.1, 10.4, 9.9, 10.8, 10.1, 10.6];

# Fit seconds = a + b*modules the linear-algebra way: build the design matrix,
# then solve the normal equations (A^T A) x = A^T y.
def design as list of list of float init [];
for (def m in $modules) {
    $design[] = [1.0, $m];
}

def at as list of list of float init linalg.transpose($design);
def lhs as list of list of float init linalg.matmul($at, $design);
def rhs as list of float init linalg.matmul($at, $seconds);
def fit as list of float init linalg.solve($lhs, $rhs);
io.printf("normal equations  a=%f|prec=4  b=%f|prec=4\n", $fit[0], $fit[1]);

# The stats library reaches the same line by its own route.
def ols as stats.Regression init stats.linearRegression($modules, $seconds);
io.printf(
    "stats regression  a=%f|prec=4  b=%f|prec=4  r2=%f|prec=4\n",
    $ols.intercept,
    $ols.slope,
    $ols.r2);

# The identities hold, to floating-point precision.
def residual as list of list of float init linalg.sub(
    linalg.matmul($lhs, linalg.inverse($lhs)),
    linalg.identity(2));
io.printf(
    "det=%f|prec=1  norm(A A^-1 - I)=%f|sci=true|prec=1\n",
    linalg.determinant($lhs),
    linalg.norm($residual));

# A singular matrix raises rather than handing back nonsense.
try {
    def singular as list of list of float init [[1.0, 2.0], [2.0, 4.0]];
    io.printf("%v\n", linalg.inverse($singular));
} catch (e) {
    io.printf("singular          %s\n", $e.message);
}
