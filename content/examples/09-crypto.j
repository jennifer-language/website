# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <jennifer@mplx.dev>
# pragma-jennifer-version: >=0.25.0

/**
 * Real primitives, not stubs: Ed25519 signatures, AES-256-GCM sealing, PBKDF2
 * key stretching and ML-KEM-768 post-quantum key agreement, all from the
 * built-in `crypto` library.
 * @module crypto
 * @author mplx <jennifer@mplx.dev>
 * @license LGPL-3.0-only
 */
use io;
use crypto;
use convert;

def manifest as bytes init convert.bytesFromString("scheduler 1.4.0", "utf-8");

# Ed25519: sign with the private half, verify with the public half alone.
def keys as crypto.Keypair init crypto.signKeypair();
def signature as bytes init crypto.sign($keys.private, $manifest);
io.printf("signature ok      %t\n", crypto.verify($keys.public, $manifest, $signature));

def tampered as bytes init convert.bytesFromString("scheduler 1.4.1", "utf-8");
io.printf("tampered rejected %t\n", not crypto.verify($keys.public, $tampered, $signature));

# A passphrase is low entropy, so it is stretched before it becomes a key.
def salt as bytes init crypto.randBytes(16);
def phrase as bytes init convert.bytesFromString("correct horse battery staple", "utf-8");
def key as bytes init crypto.pbkdf2($phrase, $salt, 200000, 32, "sha256");

# AES-256-GCM. The nonce is generated and prepended for you - one less thing
# to get catastrophically wrong.
def sealed as bytes init crypto.encrypt($key, $manifest);
def opened as bytes init crypto.decrypt($key, $sealed);
io.printf(
    "sealed %d bytes -> opened \"%s\"\n",
    len($sealed),
    convert.stringFromBytes($opened, "utf-8"));

# Opening with the wrong key is an authentication failure, not garbage.
try {
    def wrong as bytes init crypto.decrypt(crypto.randBytes(32), $sealed);
    io.printf("unreachable\n");
} catch (e) {
    io.printf("wrong key         %s\n", $e.message);
}

# ML-KEM-768: agree on a secret that a quantum computer cannot recover. The
# sender encapsulates under the public key; only the private key opens it.
def kem as crypto.Keypair init crypto.mlkemKeypair();
def enc as crypto.Encapsulation init crypto.mlkemEncapsulate($kem.public);
def secret as bytes init crypto.mlkemDecapsulate($kem.private, $enc.ciphertext);
io.printf("ml-kem agreed     %t\n", crypto.hmacEqual($enc.sharedSecret, $secret));

# The shared secret is key material, not a key: derive one, then seal with it.
def info as bytes init convert.bytesFromString("deck transfer", "utf-8");
def session as bytes init crypto.hkdf($secret, $salt, $info, 32, "sha256");
def wire as bytes init crypto.encrypt($session, $manifest);
io.printf("ml-kem sealed     %d-byte ciphertext + %d bytes\n", len($enc.ciphertext), len($wire));
