"""FCM push notification adapter (BE7 / BE-SYS1).

- Development/Test: ConsoleFcmAdapter (logs sanitized summary, never leaks tokens/bank details).
- Staging/Production: FirebaseFcmAdapter (firebase-admin + FIREBASE_CREDENTIALS_JSON or FIREBASE_CREDENTIALS_PATH).
"""

from __future__ import annotations

import base64
import binascii
import json
import logging
import threading
from abc import ABC, abstractmethod

logger = logging.getLogger(__name__)
_FCM_INIT_LOCK = threading.Lock()


def _parse_credentials_json(raw: str) -> dict:
    """Parse FIREBASE_CREDENTIALS_JSON from raw JSON string or base64-encoded JSON."""
    text = raw.strip()
    if not text:
        raise ValueError("Empty firebase credentials JSON")
    if text.startswith("{"):
        data = json.loads(text)
    else:
        decoded = base64.b64decode(text, validate=True).decode("utf-8")
        data = json.loads(decoded)
    if not isinstance(data, dict):
        raise TypeError("Firebase credentials JSON must decode to a JSON object")
    return data


def _is_dead_token_exception(exc: Exception | None, messaging_mod: object) -> bool:
    if exc is None:
        return False
    dead_types = tuple(
        t
        for t in (
            getattr(messaging_mod, "UnregisteredError", None),
            getattr(messaging_mod, "SenderIdMismatchError", None),
        )
        if isinstance(t, type)
    )
    if dead_types and isinstance(exc, dead_types):
        return True
    code = str(getattr(exc, "code", "") or "").upper()
    if code in ("UNREGISTERED", "SENDER_ID_MISMATCH", "REGISTRATION_TOKEN_NOT_REGISTERED"):
        return True
    msg = str(exc).lower()
    return "requested entity was not found" in msg or "not a valid fcm registration token" in msg


class FcmSender(ABC):
    """Interface gửi push notification qua FCM."""

    @abstractmethod
    def send_push(
        self,
        *,
        tokens: list[str],
        title: str,
        body: str,
        data: dict[str, str],
    ) -> list[str]:
        """Gửi push tới danh sách FCM tokens, trả về danh sách token chết cần xóa."""


class ConsoleFcmAdapter(FcmSender):
    """Dev adapter: log sự kiện gửi FCM, che toàn bộ token & dữ liệu nhạy cảm."""

    def send_push(
        self,
        *,
        tokens: list[str],
        title: str,
        body: str,
        data: dict[str, str],
    ) -> list[str]:
        if not tokens:
            return []
        logger.info(
            "[DEV FCM] Push to %d device(s) | event_type=%s resource=%s:%s",
            len(tokens),
            data.get("event_type", ""),
            data.get("resource_type", ""),
            data.get("resource_id", ""),
        )
        return []


class FirebaseFcmAdapter(FcmSender):
    """Staging/Prod adapter: gửi push thật qua Firebase Admin SDK."""

    def __init__(
        self,
        *,
        credentials_path: str = "",
        credentials_json: str = "",
    ) -> None:
        self.credentials_path = credentials_path.strip()
        self.credentials_json = credentials_json.strip()
        self._initialized = False

    def _build_certificate(self, credentials_mod: object):
        if self.credentials_json:
            cert_dict = _parse_credentials_json(self.credentials_json)
            return credentials_mod.Certificate(cert_dict)  # type: ignore[attr-defined]
        return credentials_mod.Certificate(self.credentials_path)  # type: ignore[attr-defined]

    def _ensure_app(self) -> None:
        if self._initialized:
            return
        import firebase_admin  # type: ignore[import-untyped]
        from firebase_admin import credentials  # type: ignore[import-untyped]

        with _FCM_INIT_LOCK:
            if not firebase_admin._apps:
                try:
                    cred = self._build_certificate(credentials)
                except (TypeError, ValueError, binascii.Error, json.JSONDecodeError) as exc:
                    raise RuntimeError(f"Invalid Firebase credentials: {type(exc).__name__}") from exc
                firebase_admin.initialize_app(cred)
            self._initialized = True

    def send_push(
        self,
        *,
        tokens: list[str],
        title: str,
        body: str,
        data: dict[str, str],
    ) -> list[str]:
        if not tokens:
            return []
        self._ensure_app()
        from firebase_admin import messaging  # type: ignore[import-untyped]

        msg = messaging.MulticastMessage(
            tokens=tokens,
            notification=messaging.Notification(title=title, body=body),
            data={k: str(v) for k, v in data.items()},
        )
        batch_resp = messaging.send_each_for_multicast(msg)
        invalid_tokens: list[str] = []
        responses = getattr(batch_resp, "responses", None) or []
        for token, resp in zip(tokens, responses):
            if not getattr(resp, "success", True) and _is_dead_token_exception(
                getattr(resp, "exception", None), messaging
            ):
                invalid_tokens.append(token)
        return invalid_tokens


def get_fcm_sender(
    app_env: str = "development",
    credentials_path: str = "",
    credentials_json: str = "",
) -> FcmSender:
    env = app_env.strip().lower()
    if env in ("staging", "production") and (
        credentials_json.strip() or credentials_path.strip()
    ):
        return FirebaseFcmAdapter(
            credentials_path=credentials_path,
            credentials_json=credentials_json,
        )
    return ConsoleFcmAdapter()
