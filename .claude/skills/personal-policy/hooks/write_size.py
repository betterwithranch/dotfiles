#!/usr/bin/env python3
"""
PreToolUse guard that blocks oversized Write content.

Large writes cause socket disconnections, so a Write past the limit is
denied with instructions to split it into a smaller Write plus follow-up
Edits.
"""

import json
import sys

MAX_CHARS = 6000


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except json.JSONDecodeError:
        sys.exit(0)

    if data.get("tool_name") != "Write":
        sys.exit(0)

    content = data.get("tool_input", {}).get("content", "")
    length = len(content)
    if length <= MAX_CHARS:
        sys.exit(0)

    print(
        f"BLOCKED: Write content is {length} characters (limit: {MAX_CHARS}). "
        f"Large writes cause socket disconnections. Break this into smaller "
        f"steps:\n"
        f"  1. Write the first ~{MAX_CHARS} chars of the file\n"
        f"  2. Use Edit to append remaining sections incrementally\n"
        f"Or use Edit with targeted replacements if modifying an existing file.",
        file=sys.stderr,
    )
    sys.exit(2)


if __name__ == "__main__":
    main()
