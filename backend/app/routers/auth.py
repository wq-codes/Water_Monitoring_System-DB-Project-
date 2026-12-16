from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import OAuth2PasswordRequestForm

from app.dependencies import (
    USER_SQL,
    AdminDep,
    ConfigDep,
    SessionDep,
    UserDep,
    call_one,
)
from app.schemas import ConsumerCreate, DataResponse, EmployeeCreate, Login, Token, User
from app.security import DUMMY_HASH, create_token, hash_password, verify_password

router = APIRouter(tags=["Accounts"])


def authenticate(username: str, password: str, session, settings) -> Token:
    row = session.one(
        "SELECT u.user_id, u.password_hash, u.account_status FROM SystemUser AS u "
        "WHERE u.username = %s OR u.email = %s LIMIT 1",
        (username.strip().lower(), username.strip().lower()),
    )
    verified = verify_password(password, row["password_hash"] if row else DUMMY_HASH)
    if not row or not verified or row["account_status"] != "Active":
        raise HTTPException(
            401, "Invalid username or password", headers={"WWW-Authenticate": "Bearer"}
        )
    user = User.model_validate(session.one(USER_SQL + " WHERE u.user_id = %s", (row["user_id"],)))
    return Token(
        access_token=create_token(user.user_id, settings),
        expires_in=settings.access_token_minutes * 60,
        user=user,
    )


@router.post("/auth/register", response_model=DataResponse, status_code=201)
def register(payload: ConsumerCreate, session: SessionDep):
    return call_one(
        session,
        "sp_register_consumer",
        payload.username,
        str(payload.email),
        hash_password(payload.password.get_secret_value()),
        payload.consumer_name,
        payload.phone,
        payload.service_address,
    )


@router.post("/auth/login", response_model=Token)
def login(payload: Login, session: SessionDep, settings: ConfigDep):
    return authenticate(payload.username, payload.password.get_secret_value(), session, settings)


@router.post("/auth/token", response_model=Token)
def token(
    form: Annotated[OAuth2PasswordRequestForm, Depends()], session: SessionDep, settings: ConfigDep
):
    if len(form.username) > 254 or len(form.password) > 128:
        raise HTTPException(
            401, "Invalid username or password", headers={"WWW-Authenticate": "Bearer"}
        )
    return authenticate(form.username, form.password, session, settings)


@router.get("/auth/me", response_model=User)
def me(user: UserDep):
    return user


@router.post("/employees", response_model=DataResponse, status_code=201)
def create_employee(payload: EmployeeCreate, session: SessionDep, user: AdminDep):
    return call_one(
        session,
        "sp_create_employee",
        payload.username,
        str(payload.email),
        hash_password(payload.password.get_secret_value()),
        payload.role_name,
    )
