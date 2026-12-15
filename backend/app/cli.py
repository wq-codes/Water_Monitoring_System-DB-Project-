import argparse
import getpass
import sys

from mysql.connector import Error as MySQLError
from pydantic import ValidationError

from app.config import get_settings
from app.database import Database
from app.errors import DomainError
from app.schemas import AccountCreate
from app.security import hash_password


def main() -> int:
    parser = argparse.ArgumentParser(description="Private water monitoring setup")
    parser.add_argument("command", choices=["create-admin"])
    parser.add_argument("--username", required=True)
    parser.add_argument("--email", required=True)
    args = parser.parse_args()
    password = getpass.getpass("Administrator password: ")
    if password != getpass.getpass("Confirm password: "):
        print("Passwords do not match", file=sys.stderr)
        return 1
    try:
        account = AccountCreate(username=args.username, email=args.email, password=password)
        database = Database(get_settings())
        with database.session() as session:
            lock = session.one("SELECT GET_LOCK('water_monitoring:first_admin', 5) AS acquired")
            if lock["acquired"] != 1:
                raise DomainError("Another administrator setup is running", 409)
            try:
                rows = session.call(
                    "sp_create_first_admin",
                    (
                        account.username,
                        str(account.email),
                        hash_password(account.password.get_secret_value()),
                    ),
                )
                session.connection.commit()
            finally:
                session.query("SELECT RELEASE_LOCK('water_monitoring:first_admin')")
        print(f"Administrator created with user_id={rows[0]['user_id']}")
    except ValidationError as exc:
        for item in exc.errors(include_input=False, include_context=False, include_url=False):
            print(f"{'.'.join(map(str, item['loc']))}: {item['msg']}", file=sys.stderr)
        return 1
    except DomainError as exc:
        print(exc.message, file=sys.stderr)
        return 1
    except MySQLError as exc:
        print(
            f"Database setup failed (MySQL error {exc.errno}); check connection and existing accounts",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
