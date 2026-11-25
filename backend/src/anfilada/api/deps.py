from typing import Annotated

from fastapi import Depends, Header
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from anfilada.core.errors import AuthError
from anfilada.db.session import get_session
from anfilada.models.user import User
from anfilada.schemas.common import Locale
from anfilada.services.accounts import session_from_token

_bearer = HTTPBearer(auto_error=False)

SessionDep = Annotated[Session, Depends(get_session)]


def current_user(
    session: SessionDep,
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)] = None,
) -> User:
    if credentials is None:
        raise AuthError("Missing bearer token")
    account = session_from_token(session, credentials.credentials)
    user = session.get(User, account.user_id)
    if user is None:
        raise AuthError("Token refers to a user that no longer exists")
    return user


def request_locale(accept_language: Annotated[str | None, Header()] = None) -> Locale:
    """Content is stored bilingually and resolved per request, so the app can switch
    language without redownloading a course."""
    if accept_language and accept_language.lower().startswith("en"):
        return "en"
    return "ru"


CurrentUser = Annotated[User, Depends(current_user)]
LocaleDep = Annotated[Locale, Depends(request_locale)]
