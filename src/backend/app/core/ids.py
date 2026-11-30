"""RFC 9562 lowercase UUIDv7 generator per HD01 §2."""

from __future__ import annotations

import secrets
import threading
import time
import uuid

_LOCK = threading.Lock()
_last_ms: int = -1
_last_rand_a: int = 0

_MAX_48_BIT = (1 << 48) - 1
_MAX_12_BIT = (1 << 12) - 1
_MAX_62_BIT = (1 << 62) - 1


def uuid7_str() -> str:
    """Generate a monotonic lowercase 36-char RFC 9562 UUIDv7 string.

    Layout (128 bits):
      - 48-bit unix_ts_ms (big-endian milliseconds since Unix epoch)
      -  4-bit ver = 0b0111 (7)
      - 12-bit rand_a (seeded randomly on new ms, incremented within same ms)
      -  2-bit var = 0b10 (RFC 4122 / RFC 9562 variant)
      - 62-bit rand_b (cryptographically random)
    """
    global _last_ms, _last_rand_a

    now_ms = time.time_ns() // 1_000_000
    if now_ms < 0:
        now_ms = 0

    with _LOCK:
        if now_ms > _last_ms:
            _last_ms = now_ms
            _last_rand_a = secrets.randbits(12)
        elif _last_rand_a < _MAX_12_BIT:
            _last_rand_a += 1
        else:
            # Sub-millisecond 12-bit counter rollover: advance monotonic ms by 1
            _last_ms += 1
            _last_rand_a = secrets.randbits(12)

        ts_ms = _last_ms & _MAX_48_BIT
        rand_a = _last_rand_a & _MAX_12_BIT

    rand_b = secrets.randbits(62) & _MAX_62_BIT
    value = (
        (ts_ms << 80)
        | (0x7 << 76)
        | (rand_a << 64)
        | (0b10 << 62)
        | rand_b
    )
    return str(uuid.UUID(int=value))
