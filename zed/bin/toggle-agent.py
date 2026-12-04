#!/usr/bin/env python3
"""Toggle Zed's agent master switch (settings.json -> agent.enabled).

Flips agent.enabled with a text-level edit that keeps JSONC comments and
formatting intact. Validates the result before an atomic replace and
aborts without touching the file on any problem.

Invoked from Zed's global tasks.json (task: "Toggle Agent-Free Mode").
"""
import json
import os
import re
import sys
import tempfile
from pathlib import Path

SETTINGS = Path(__file__).resolve().parent.parent / ".config" / "zed" / "settings.json"


def strip_jsonc(src):
    """Remove // and /* */ comments, respecting string literals."""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if c == '"':
            j = i + 1
            while j < n:
                if src[j] == "\\":
                    j += 2
                    continue
                if src[j] == '"':
                    break
                j += 1
            out.append(src[i : j + 1])
            i = j + 1
        elif c == "/" and i + 1 < n and src[i + 1] == "/":
            j = src.find("\n", i)
            i = n if j == -1 else j
        elif c == "/" and i + 1 < n and src[i + 1] == "*":
            j = src.find("*/", i)
            i = n if j == -1 else j + 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def agent_block_span(src):
    """Character span (open_brace, close_brace) of the top-level "agent" object."""
    m = re.search(r'(?m)^[ \t]*"agent"[ \t]*:[ \t]*\{', src)
    if not m:
        return None
    i = src.index("{", m.start())
    depth, j, n, in_str = 0, i, len(src), False
    while j < n:
        c = src[j]
        if in_str:
            if c == "\\":
                j += 2
                continue
            if c == '"':
                in_str = False
        elif c == '"':
            in_str = True
        elif c == "/" and j + 1 < n and src[j + 1] == "/":
            k = src.find("\n", j)
            j = n if k == -1 else k
            continue
        elif c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i, j
        j += 1
    return None


def toggle(src):
    """Return (new_src, agent_off)."""
    span = agent_block_span(src)
    if span is None:
        k = src.rstrip().rfind("}")
        if k == -1:
            raise ValueError("no top-level JSON object found")
        block = '  "agent": {\n    "enabled": false,\n  },\n'
        return src[:k] + block + src[k:], False

    i, j = span
    block = src[i : j + 1]
    m = re.search(r'"enabled"[ \t]*:[ \t]*(true|false)', block)
    if m:
        enabled_now = m.group(1) == "true"
        new_val = "false" if enabled_now else "true"
        new_block = block[: m.start(1)] + new_val + block[m.end(1) :]
        # It was enabled before, so the agent is now off.
        return src[:i] + new_block + src[j + 1 :], enabled_now

    # "agent" block exists without an "enabled" key: default is on, so disable.
    new_block = '{\n    "enabled": false,' + block[1:]
    return src[:i] + new_block + src[j + 1 :], True


def main():
    try:
        src = SETTINGS.read_text()
    except OSError as e:
        print(f"toggle-agent: cannot read {SETTINGS}: {e}", file=sys.stderr)
        return 1
    try:
        new_src, agent_off = toggle(src)
    except Exception as e:
        print(f"toggle-agent: refusing to touch settings.json: {e}", file=sys.stderr)
        return 1
    try:
        json.loads(re.sub(r",(\s*[}\]])", r"\1", strip_jsonc(new_src)))
    except Exception as e:
        print(f"toggle-agent: result failed JSONC validation: {e}", file=sys.stderr)
        return 1
    if new_src != src:
        fd, tmp = tempfile.mkstemp(dir=str(SETTINGS.parent), prefix=".settings.json.", suffix=".tmp")
        try:
            with os.fdopen(fd, "w") as f:
                f.write(new_src)
            os.replace(tmp, SETTINGS)
        except BaseException:
            if os.path.exists(tmp):
                os.unlink(tmp)
            raise
    print("agent: OFF (agent-free mode)" if agent_off else "agent: ON")
    return 0


if __name__ == "__main__":
    sys.exit(main())
