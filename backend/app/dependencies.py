from collections.abc import Iterator
from typing import Annotated

import jwt
from fastapi import Depends, HTTPException, Request
from fastapi.security import OAuth2PasswordBearer

from app.config import Settings
from app.database import Session
from app.errors import DomainError
from app.schemas import User
from app.security import read_token

oauth2 = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/token")

USER_SQL = """
SELECT u.user_id, u.username, u.email, u.account_status, u.created_at,
       r.role_name, c.consumer_id
FROM SystemUser AS u
JOIN Role AS r ON r.role_id = u.role_id
LEFT JOIN Consumer AS c ON c.user_id = u.user_id
"""


def get_config(request: Request) -> Settings:
    return request.app.state.settings


def get_session(request: Request) -> Iterator[Session]:
    with request.app.state.database.session() as session:
        yield session


SessionDep = Annotated[Session, Depends(get_session, scope="function")]
ConfigDep = Annotated[Settings, Depends(get_config)]


def current_user(
    token: Annotated[str, Depends(oauth2)], settings: ConfigDep, session: SessionDep
) -> User:
    credentials_error = HTTPException(
        401, "Invalid or expired access token", headers={"WWW-Authenticate": "Bearer"}
    )
    try:
        user_id = read_token(token, settings)
    except jwt.InvalidTokenError:
        raise credentials_error from None
    row = session.one(USER_SQL + " WHERE u.user_id = %s", (user_id,))
    if not row or row["account_status"] != "Active":
        raise credentials_error
    return User.model_validate(row)


UserDep = Annotated[User, Depends(current_user)]


def require_roles(*roles: str):
    def check(user: UserDep) -> User:
        if user.role_name not in roles:
            raise HTTPException(403, "Your role cannot perform this action")
        return user

    return check


AdminDep = Annotated[User, Depends(require_roles("Administrator"))]
StaffDep = Annotated[User, Depends(require_roles("Administrator", "Operator", "Technician"))]
OperatorDep = Annotated[User, Depends(require_roles("Administrator", "Operator"))]
MaintenanceDep = Annotated[User, Depends(require_roles("Administrator", "Technician"))]


def require_station_access(session: Session, user: User, station_id: int) -> None:
    row = session.one(
        "SELECT st.station_id, z.operator_user_id FROM MonitoringStation AS st "
        "LEFT JOIN DistributionZone AS z ON z.zone_id = st.zone_id WHERE st.station_id = %s FOR SHARE",
        (station_id,),
    )
    if not row:
        raise DomainError("Monitoring station not found", 404, "not_found")
    if user.role_name == "Operator" and row["operator_user_id"] != user.user_id:
        raise HTTPException(403, "This station is outside your assigned zones")


def consumer_scope(user: User, requested: int | None) -> int | None:
    if user.role_name != "Consumer":
        return requested
    if user.consumer_id is None:
        raise HTTPException(403, "This account has no consumer profile")
    if requested is not None and requested != user.consumer_id:
        raise HTTPException(403, "You can only access your own consumer records")
    return user.consumer_id


def page(rows: list[dict], limit: int, offset: int, *, already_sliced: bool = False) -> dict:
    selected = rows if already_sliced else rows[offset : offset + limit + 1]
    return {
        "data": selected[:limit],
        "limit": limit,
        "offset": offset,
        "has_more": len(selected) > limit,
    }


def call_one(session: Session, name: str, *params) -> dict:
    rows = session.call(name, tuple(params))
    if not rows:
        raise DomainError("The procedure returned no result", 500, "procedure_contract")
    return {"data": rows[0]}
