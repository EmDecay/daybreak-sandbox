"""Check a private organization profile without contacting its providers."""

import argparse
import json
from datetime import UTC, datetime
from pathlib import Path

from .policy import Denied, check_profile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=list("HSA"))
    parser.add_argument("file", type=Path)
    args = parser.parse_args()
    try:
        profile = json.loads(args.file.read_text())
        check_profile(profile, args.mode, datetime.now(UTC))
    except Denied as error:
        parser.exit(1, f"{args.mode}: {error}. Mode remains closed.\n")
    except (ValueError, OSError):
        parser.exit(1, "Cannot read profile JSON. Mode remains closed.\n")
    print(f"{args.mode}: profile fields valid. Entitlement unverified. Mode remains closed.")


if __name__ == "__main__":
    main()
