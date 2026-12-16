from datetime import UTC, datetime, timedelta

import jwt
from pwdlib import PasswordHash
from pwdlib.exceptions import UnknownHashError

from app.config import Settings

password_hasher = PasswordHash.recommended()
DUMMY_HASH = password_hasher.hash("invalid-password-for-constant-work")


def hash_password(password: str) -> str:
    return password_hasher.hash(password)


def verify_password(password: str, encoded: str) -> bool:
    try:
        return password_hasher.verify(password, encoded)
    except (UnknownHashError, ValueError):
        return False


def create_token(user_id: int, settings: Settings) -> str:
    now = datetime.now(UTC)
    return jwt.encode(
        {
            "sub": str(user_id),
            "iat": now,
            "exp": now + timedelta(minutes=settings.access_token_minutes),
            "iss": settings.jwt_issuer,
            "aud": settings.jwt_audience,
            "type": "access",
        },
        settings.jwt_secret.get_secret_value(),
        algorithm="HS256",
    )


def read_token(token: str, settings: Settings) -> int:
    payload = jwt.decode(
        token,
        settings.jwt_secret.get_secret_value(),
        algorithms=["HS256"],
        audience=settings.jwt_audience,
        issuer=settings.jwt_issuer,
        options={"require": ["sub", "exp", "iat", "iss", "aud", "type"]},
    )
    subject = payload["sub"]
    if (
        payload["type"] != "access"
        or not isinstance(subject, str)
        or not subject.isascii()
        or not subject.isdigit()
    ):
        raise jwt.InvalidTokenError("Invalid token subject")
    user_id = int(subject)
    if not 0 < user_id <= 4294967295:
        raise jwt.InvalidTokenError("Invalid token subject")
    return user_id
