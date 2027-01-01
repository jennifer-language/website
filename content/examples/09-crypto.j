# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.31.0

/**
 * Real primitives, not stubs: ML-DSA-65 post-quantum signatures, AES-256-GCM sealing,
 * PBKDF2 key stretching and ML-KEM-768 post-quantum key agreement, all from the
 * built-in `crypto` library.
 * @module crypto
 * @author mplx <mplx@jennifer-lang.dev>
 * @license LGPL-3.0-only
 */
use io;
use crypto;
use binary;
use hash;
use encoding;

def manifest as bytes init encoding.encode("utf-8", "scheduler 1.4.0");

# ML-DSA-65: sign with the private half, verify with the public half alone.
def keys as crypto.Keypair init crypto.keypair("mldsa65");
def signature as bytes init crypto.sign("mldsa65", $manifest, $keys.private);
io.printf("signature ok      %t\n", crypto.verify("mldsa65", $manifest, $signature, $keys.public));

def tampered as bytes init encoding.encode("utf-8", "scheduler 1.4.1");
def forged as bool init crypto.verify("mldsa65", $tampered, $signature, $keys.public);
io.printf("tampered rejected %t\n", not $forged);

# A passphrase is low entropy, so it is stretched before it becomes a key.
def salt as bytes init crypto.randBytes(16);
def phrase as bytes init encoding.encode("utf-8", "correct horse battery staple");
def key as bytes init crypto.deriveKey(
    "pbkdf2-sha256",
    $phrase,
    $salt,
    32,
    crypto.KdfParams{iterations: 200000});

# AES-256-GCM. A fresh random nonce per message, never reused under one key,
# travels in the clear in front of the box. No additional data here.
def noAad as bytes;
def nonce as bytes init crypto.randBytes(12);
def sealed as bytes init binary.concat(
    $nonce,
    crypto.encrypt("aes-gcm", $manifest, $key, $nonce, $noAad));
def opened as bytes init crypto.decrypt("aes-gcm", $sealed[12..], $key, $sealed[0..12], $noAad);
io.printf("sealed %d bytes -> opened \"%s\"\n", len($sealed), encoding.decode("utf-8", $opened));

# Opening with the wrong key is an authentication failure, not garbage.
try {
    def wrong as bytes init crypto.decrypt(
        "aes-gcm",
        $sealed[12..],
        crypto.randBytes(32),
        $nonce,
        $noAad);
    io.printf("unreachable\n");
} catch (e) {
    io.printf("wrong key         %s\n", $e.message);
}

# ML-KEM-768: agree on a secret that a quantum computer cannot recover. The
# sender encapsulates under the public key; only the private key opens it.
def kem as crypto.Keypair init crypto.keypair("mlkem768");
def enc as crypto.Encapsulation init crypto.encapsulate("mlkem768", $kem.public);
def secret as bytes init crypto.decapsulate("mlkem768", $enc.ciphertext, $kem.private);
io.printf("ml-kem agreed     %t\n", hash.equal($enc.sharedSecret, $secret));

# The shared secret is key material, not a key: derive one, then seal with it.
def info as bytes init encoding.encode("utf-8", "deck transfer");
def session as bytes init crypto.deriveKey(
    "hkdf-sha256",
    $secret,
    $salt,
    32,
    crypto.KdfParams{info: $info});
def wireNonce as bytes init crypto.randBytes(12);
def wire as bytes init binary.concat(
    $wireNonce,
    crypto.encrypt("aes-gcm", $manifest, $session, $wireNonce, $noAad));
io.printf("ml-kem sealed     %d-byte ciphertext + %d bytes\n", len($enc.ciphertext), len($wire));
