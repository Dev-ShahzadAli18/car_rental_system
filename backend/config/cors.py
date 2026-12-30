"""Minimal CORS middleware for local Flutter Web development."""

import re

from django.conf import settings
from django.http import HttpResponse

_LOCAL_ORIGIN_RE = re.compile(r'^https?://(localhost|127\.0\.0\.1)(:\d+)?$')
_ALLOWED_METHODS = 'GET, POST, PUT, PATCH, DELETE, OPTIONS'
_ALLOWED_HEADERS = 'Authorization, Content-Type, Accept'


def _is_allowed_origin(origin: str) -> bool:
    if not origin:
        return False
    allowed = getattr(settings, 'CORS_ALLOWED_ORIGINS', ())
    if origin in allowed:
        return True
    return bool(settings.DEBUG and _LOCAL_ORIGIN_RE.match(origin))


class LocalWebCorsMiddleware:
    """Allow browser requests from localhost Flutter Web dev servers."""

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        origin = request.headers.get('Origin', '')
        allowed = _is_allowed_origin(origin)

        if request.method == 'OPTIONS' and allowed:
            response = HttpResponse(status=204)
        else:
            response = self.get_response(request)

        if allowed:
            response['Access-Control-Allow-Origin'] = origin
            response['Access-Control-Allow-Methods'] = _ALLOWED_METHODS
            response['Access-Control-Allow-Headers'] = _ALLOWED_HEADERS
            response['Access-Control-Max-Age'] = '86400'
            existing_vary = response.get('Vary')
            if not existing_vary:
                response['Vary'] = 'Origin'
            elif 'origin' not in existing_vary.lower():
                response['Vary'] = f'{existing_vary}, Origin'

        return response
