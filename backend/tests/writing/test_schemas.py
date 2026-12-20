import pytest
from pydantic import ValidationError

from api.modules.writing.schemas import TextCheckRequest


def test_blank_text_is_rejected():
    with pytest.raises(ValidationError):
        TextCheckRequest(text="   ")


def test_text_with_spaces_around_is_kept_unchanged():
    request = TextCheckRequest(text="  Hello world  ")
    assert request.text == "  Hello world  "