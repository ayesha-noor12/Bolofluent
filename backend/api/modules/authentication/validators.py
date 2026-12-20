import re

PASSWORD_MIN = 8
PASSWORD_MAX = 72  # Supabase (bcrypt) limit


def validate_password_strength(password: str) -> str:
    if len(password) < PASSWORD_MIN:
        raise ValueError(f"Password must be at least {PASSWORD_MIN} characters")
    if len(password.encode()) > PASSWORD_MAX:
        raise ValueError(f"Password must be at most {PASSWORD_MAX} bytes")
    if password != password.strip():
        raise ValueError("Password must not start or end with spaces")
    checks = [
        (r"[a-z]", "a lowercase letter"),
        (r"[A-Z]", "an uppercase letter"),
        (r"\d", "a number"),
        (r"[^\w\s]|_", "a special character"),  # a space does not count
    ]
    missing = [label for pattern, label in checks if not re.search(pattern, password)]
    if missing:
        raise ValueError("Password must contain " + ", ".join(missing))
    return password


def validate_signup_name(name: str) -> str:
    """Sign-up accepts one name made of letters only: no numbers, spaces or symbols."""
    name = name.strip()
    if not name.isalpha():
        raise ValueError("Enter one name using letters only (no numbers, spaces or symbols)")
    return clean_full_name(name)


def validate_gmail(email: str) -> str:
    email = email.lower()
    if not email.endswith("@gmail.com"):
        raise ValueError("Email must be a Gmail address ending in @gmail.com")
    return email


def clean_full_name(name: str) -> str:
    name = " ".join(name.split())
    if len(name) < 2:
        raise ValueError("Full name must be at least 2 characters")
    if len(name) > 100:
        raise ValueError("Full name must be at most 100 characters")
    return name
