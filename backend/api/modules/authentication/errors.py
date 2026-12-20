import logging

from fastapi import FastAPI, HTTPException, Request, status
from fastapi.exception_handlers import http_exception_handler, request_validation_exception_handler
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

logger = logging.getLogger("api.errors")


class AppError(Exception):
    """An error whose message is safe to show to the user."""

    def __init__(self, status_code: int, message: str):
        self.status_code = status_code
        self.message = message
        super().__init__(message)


def _envelope(status_code: int, message: str) -> JSONResponse:
    return JSONResponse(status_code=status_code, content={"success": False, "message": message, "data": None})


# Only the login module's routes use the {success, message, data} envelope.
# Every other module keeps FastAPI's normal {"detail": ...} errors.
AUTH_PREFIX = "/api/"


def _is_auth_route(request: Request) -> bool:
    return request.url.path.startswith(AUTH_PREFIX)


def register_exception_handlers(app: FastAPI) -> None:
    @app.exception_handler(AppError)
    async def _app_error(_: Request, exc: AppError):
        return _envelope(exc.status_code, exc.message)

    @app.exception_handler(HTTPException)
    async def _http_error(request: Request, exc: HTTPException):
        if not _is_auth_route(request):
            return await http_exception_handler(request, exc)
        return _envelope(exc.status_code, str(exc.detail))

    @app.exception_handler(RequestValidationError)
    async def _validation_error(request: Request, exc: RequestValidationError):
        if not _is_auth_route(request):
            return await request_validation_exception_handler(request, exc)
        first = exc.errors()[0] if exc.errors() else {}
        field = ".".join(str(p) for p in first.get("loc", [])[1:]) or "request"
        msg = str(first.get("msg", "Invalid input")).removeprefix("Value error, ")
        return _envelope(422, f"{field}: {msg}")

    @app.exception_handler(Exception)
    async def _unhandled(request: Request, exc: Exception):
        logger.exception("Unhandled error: %s", type(exc).__name__)
        return _envelope(status.HTTP_500_INTERNAL_SERVER_ERROR, "Something went wrong. Please try again.")
