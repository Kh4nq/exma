"""FCM push notification adapter (BE7).

- Development/Test: ConsoleFcmAdapter (logs sanitized summary, never leaks tokens/bank details).
- Production: FirebaseFcmAdapter (requires firebase-admin + FIREBASE_CREDENTIALS_PATH).
"""

from __future__ import annotations

import logging
import threading
from abc import ABC, abstractmethod

logger = logging.getLogger(__name__)
_FCM_INIT_LOCK = threading.Lock()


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
    ) -> None:
        """Gửi push tới danh sách FCM tokens."""


class ConsoleFcmAdapter(FcmSender):
    """Dev adapter: log sự kiện gửi FCM, che toàn bộ token & dữ liệu nhạy cảm."""

    def send_push(
        self,
        *,
        tokens: list[str],
        title: str,
        body: str,
        data: dict[str, str],
    ) -> None:
        if not tokens:
            return
        logger.info(
            "[DEV FCM] Push to %d device(s) | event_type=%s resource=%s:%s",
            len(tokens),
            data.get("event_type", ""),
            data.get("resource_type", ""),
            data.get("resource_id", ""),
        )


class FirebaseFcmAdapter(FcmSender):
    """Prod adapter: gửi push thật qua Firebase Admin SDK."""

    def __init__(self, credentials_path: str) -> None:
        self.credentials_path = credentials_path
        self._initialized = False

    def _ensure_app(self) -> None:
        if self._initialized:
            return
        import firebase_admin  # type: ignore[import-untyped]
        from firebase_admin import credentials  # type: ignore[import-untyped]

        with _FCM_INIT_LOCK:
            if not firebase_admin._apps:
                cred = credentials.Certificate(self.credentials_path)
                firebase_admin.initialize_app(cred)
            self._initialized = True

    def send_push(
        self,
        *,
        tokens: list[str],
        title: str,
        body: str,
        data: dict[str, str],
    ) -> None:
        if not tokens:
            return
        self._ensure_app()
        from firebase_admin import messaging  # type: ignore[import-untyped]

        msg = messaging.MulticastMessage(
            tokens=tokens,
            notification=messaging.Notification(title=title, body=body),
            data={k: str(v) for k, v in data.items()},
        )
        messaging.send_each_for_multicast(msg)


def get_fcm_sender(app_env: str = "development", credentials_path: str = "") -> FcmSender:
    if app_env == "production" and credentials_path:
        return FirebaseFcmAdapter(credentials_path=credentials_path)
    return ConsoleFcmAdapter()
