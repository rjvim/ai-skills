#!/usr/bin/env python3
"""Render the ai-skills status line through Codex's MCP provider API."""

from __future__ import annotations

import json
import math
import os
import subprocess
import sys
from pathlib import Path
from typing import Any

URI = "ui://rjvim-statusline/footer"
TOOL = {
    "name": "statusline",
    "title": "RJVIM status line",
    "description": "Show context, account limits, and model in the Codex footer.",
    "inputSchema": {"type": "object", "properties": {}},
    "_meta": {
        "openai/ui": {"entrypoints": [{"type": "statusline", "resourceUri": URI}]}
    },
}

CYAN = "cyan"
GREEN = "green"
YELLOW = "yellow"
ORANGE = "#ff8700"
RED = "red"
MAGENTA = "magenta"
GRAY = "#808080"
TRACK = "#444444"


def number(value: Any) -> float | None:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return None
    return float(value) if math.isfinite(value) else None


def color_for(percent: float) -> str:
    if percent >= 80:
        return RED
    if percent >= 65:
        return ORANGE
    if percent >= 50:
        return YELLOW
    return GREEN


def text(value: str, color: str = GRAY) -> dict[str, Any]:
    props: dict[str, Any] = {"color": color}
    if value != value.strip():
        props["preserveWhitespace"] = True
    return {"type": "text", "props": props, "children": [value]}


def meter(percent: float) -> dict[str, Any]:
    bounded = max(0.0, min(100.0, percent))
    filled = min(10, int(math.floor(bounded / 10.0 + 0.5)))
    if percent > 0 and filled == 0:
        filled = 1
    level = color_for(percent)
    cells = [
        {"type": "row", "props": {"gap": 0, "background": level if i < filled else TRACK},
         "children": [" "]}
        for i in range(10)
    ]
    return {"type": "row", "props": {"gap": 0}, "children": cells}


def metric(label: str, percent: float, *, bar: bool = False) -> dict[str, Any]:
    rounded = int(math.floor(percent + 0.5))
    value_color = color_for(percent)
    children: list[Any] = [text(label)]
    if bar:
        children.extend([meter(percent), text(f"{rounded}%", value_color)])
    else:
        children.append(text(f"{rounded}%", value_color))
    return {"type": "row", "props": {"gap": 1}, "children": children}


def folder_label(cwd: str) -> str:
    path = Path(cwd).expanduser()
    home = Path.home()
    try:
        relative = path.relative_to(home)
    except ValueError:
        relative = None
    if path == home:
        return "~/"
    if relative is not None:
        parts = relative.parts
        if len(parts) == 1:
            return f"~/{parts[0]}"
        return f"{parts[-2]}/{parts[-1]}"
    if path == Path("/"):
        return "/"
    parent = path.parent.name
    return f"{parent}/{path.name}" if parent else f"/{path.name}"


def git_left(cwd: str) -> list[Any]:
    try:
        status = subprocess.run(
            ["git", "-C", cwd, "--no-optional-locks", "status", "--porcelain=v1", "--branch"],
            capture_output=True, text=True, timeout=0.35, check=True,
        ).stdout.splitlines()
        details = subprocess.run(
            ["git", "-C", cwd, "--no-optional-locks", "rev-parse", "--show-toplevel",
             "--git-dir", "--git-common-dir", "--short", "HEAD"],
            capture_output=True, text=True, timeout=0.35, check=True,
        ).stdout.splitlines()
        if len(details) != 4:
            return [text(folder_label(cwd), CYAN)]
        root, git_dir, common_dir, short_head = details
        header = next((line[3:] for line in status if line.startswith("## ")), "")
        branch = header.split("...", 1)[0]
        if branch.startswith("HEAD ") or not branch:
            branch = short_head
        label = folder_label(cwd)
        if os.path.normpath(git_dir) != os.path.normpath(common_dir):
            label += f"@{Path(root).name}"
        clean = len(status) <= 1
        state = "clean" if clean else "dirty"
        state_color = GREEN if clean else YELLOW
        return [
            text(label, CYAN),
            text(" · "),
            text(branch, CYAN),
            text(" · "),
            text(state, state_color),
        ]
    except (OSError, subprocess.SubprocessError):
        return [text(folder_label(cwd), CYAN)]


def limit_label(window: dict[str, Any]) -> str | None:
    minutes = number(window.get("window_minutes"))
    if minutes is None:
        return None
    rounded = int(math.floor(minutes + 0.5))
    known = {300: "5h", 1440: "day", 10080: "week", 43200: "month", 525600: "year"}
    if rounded in known:
        return known[rounded]
    if rounded > 0 and rounded < 1440 and rounded % 60 == 0:
        return f"{rounded // 60}h"
    if rounded > 0 and rounded < 10080 and rounded % 1440 == 0:
        return f"{rounded // 1440}d"
    if rounded > 0 and rounded % 10080 == 0:
        return f"{rounded // 10080}w"
    return None


def limit_metrics(account: dict[str, Any]) -> list[tuple[str, float]]:
    candidates: dict[str, set[float]] = {}
    for snapshot in account.get("rate_limits", []):
        if not isinstance(snapshot, dict):
            continue
        for key in ("primary_limit", "secondary_limit"):
            window = snapshot.get(key)
            if not isinstance(window, dict):
                continue
            label = limit_label(window)
            used = number(window.get("used_percent"))
            if label and used is not None:
                candidates.setdefault(label, set()).add(used)
    # If account data has multiple different buckets for a window, avoid
    # presenting an arbitrary one as the active model's allowance.
    unique = [(label, next(iter(values))) for label, values in candidates.items() if len(values) == 1]
    return unique


def reasoning_suffix(model: dict[str, Any]) -> str:
    reasoning = str(model.get("reasoning_level") or "").strip().lower()
    thinking = reasoning not in ("", "none", "off", "disabled", "false")
    tier = " ".join(str(model.get(key) or "") for key in ("service_tier", "service_tier_display_name"))
    fast = "fast" in tier.lower()
    flags = []
    if thinking:
        flags.append("Thinking")
    if fast:
        flags.append("Fast")
    return f" ({', '.join(flags)})" if flags else ""


def render(state: dict[str, Any]) -> dict[str, Any] | None:
    thread = state.get("thread") or {}
    workspace = thread.get("workspace") or {}
    cwd = workspace.get("cwd")
    if not isinstance(cwd, str) or not cwd:
        cwd = os.getcwd()
    left_children = git_left(cwd)
    left = {"type": "row", "props": {"gap": 0}, "children": left_children}

    right_children: list[Any] = []
    usage = thread.get("usage") or {}
    context = usage.get("context") or {}
    context_used = number(context.get("used_percentage"))
    if context_used is not None:
        right_children.append(metric("ctx", context_used, bar=True))

    for label, percent in limit_metrics(state.get("account") or {}):
        right_children.append(metric(label, percent))

    model = thread.get("model") or {}
    model_name = model.get("display_name")
    if isinstance(model_name, str) and model_name.strip():
        right_children.append(text(model_name + reasoning_suffix(model), MAGENTA))

    if not right_children:
        return {"type": "row", "props": {"gap": 0}, "children": [left]}
    right = {"type": "row", "props": {"gap": 2}, "children": right_children}
    return {
        "type": "row",
        "props": {"gap": 2, "justify": "between", "wrap": "nowrap"},
        "children": [left, right],
    }


def respond(method: str, params: dict[str, Any]) -> dict[str, Any]:
    if method == "initialize":
        return {
            "protocolVersion": "2025-06-18",
            "capabilities": {"tools": {}, "resources": {}},
            "serverInfo": {"name": "rjvim-statusline", "version": "1.0"},
        }
    if method == "ping":
        return {}
    if method == "tools/list":
        return {"tools": [TOOL]}
    if method == "tools/call":
        if params.get("name") != TOOL["name"]:
            raise ValueError("Unknown tool name")
        return {"content": [{"type": "text", "text": f"Footer resource: {URI}"}]}
    if method == "resources/list":
        return {"resources": [{"name": "footer", "uri": URI, "mimeType": "application/json"}]}
    if method == "resources/templates/list":
        return {"resourceTemplates": []}
    if method == "resources/read":
        if params.get("uri") != URI:
            raise ValueError("Unknown resource URI")
        state = params.get("_meta", {}).get("com.openai/codex-statusline-state", {})
        tree = render(state)
        return {
            "contents": [{
                "uri": URI,
                "mimeType": "application/json",
                "text": json.dumps(tree, ensure_ascii=False),
            }]
        }
    raise KeyError(method)


def main() -> None:
    for line in sys.stdin.buffer:
        reply: dict[str, Any] = {"jsonrpc": "2.0", "id": None}
        try:
            request = json.loads(line)
            if not isinstance(request, dict) or not isinstance(request.get("method"), str):
                reply["error"] = {"code": -32600, "message": "Invalid request"}
            elif "id" not in request:
                continue
            else:
                reply["id"] = request["id"]
                reply["result"] = respond(request["method"], request.get("params", {}))
        except json.JSONDecodeError:
            reply["error"] = {"code": -32700, "message": "Parse error"}
        except KeyError:
            reply["error"] = {"code": -32601, "message": "Method not found"}
        except (TypeError, ValueError, AttributeError):
            reply["error"] = {"code": -32602, "message": "Invalid parameters"}
        print(json.dumps(reply, ensure_ascii=False), flush=True)


if __name__ == "__main__":
    main()
