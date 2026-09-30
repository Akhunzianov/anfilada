class DomainError(Exception):
    """Base for errors the API layer maps to an HTTP status.

    `code` is a stable machine-readable string; the app maps it to a localised message,
    so renaming a code is a breaking API change.
    """

    code = "domain_error"
    status_code = 400

    def __init__(self, detail: str) -> None:
        super().__init__(detail)
        self.detail = detail


class NotFoundError(DomainError):
    code = "not_found"
    status_code = 404


class ConflictError(DomainError):
    code = "conflict"
    status_code = 409


class AuthError(DomainError):
    code = "auth_failed"
    status_code = 401


class WrongCheckinAnswerError(DomainError):
    code = "wrong_checkin_answer"
    status_code = 400


class InsufficientCoinsError(DomainError):
    code = "insufficient_coins"
    status_code = 409


class ItemNotOwnedError(DomainError):
    code = "item_not_owned"
    status_code = 409
