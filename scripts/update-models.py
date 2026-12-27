#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Chris

"""Takes the models of the Hugging Face Hub that are not the ones of models/.

They are read at the last commit of the main branch, which models.json keeps with their scores.
A model that the Hub does not have stays. Prints what changed, in Markdown, and nothing when all
is up to date.
"""

import json
import re
import urllib.parse
import urllib.request
from pathlib import Path

HUB = "https://huggingface.co"
REPOSITORY = "goabonga/flipper-llm"
ROOT = Path(__file__).resolve().parents[1]
MODELS = ROOT / "models"
RECORD = ROOT / "models.json"
# Its weights have to fit the memory of the Flipper, next to the application.
LARGEST = 100 * 1024
NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9 -]{0,30}")


def fetch(path: str) -> bytes:
    with urllib.request.urlopen(f"{HUB}/{path}", timeout=60) as response:
        return response.read()


def check(name: str, content: bytes) -> None:
    if not NAME.fullmatch(name):
        raise SystemExit(f"{name!r} cannot be the name of a model")
    if not content.startswith(b"TLM1") or len(content) > LARGEST:
        raise SystemExit(f"{name} is not a model that a Flipper can run")


def percent(score: float | None) -> str:
    return "unknown" if score is None else f"{score:.1%}"


def main() -> None:
    hub = json.loads(fetch(f"api/models/{REPOSITORY}"))
    revision = hub["sha"]
    files = {entry["rfilename"] for entry in hub["siblings"]}
    scores = json.loads(RECORD.read_text())["scores"] if RECORD.exists() else {}

    rows = []
    for file in sorted(files, key=str.lower):
        if "/" in file or not file.endswith(".tlm"):
            continue
        name = file.removesuffix(".tlm")
        at = f"{REPOSITORY}/resolve/{revision}"
        content = fetch(f"{at}/{urllib.parse.quote(file)}")
        check(name, content)
        path = MODELS / file
        if path.exists() and path.read_bytes() == content:
            continue
        before, now = scores.pop(name, None), None
        if f"scores/{name}.json" in files:
            report = json.loads(fetch(f"{at}/scores/{urllib.parse.quote(name)}.json"))
            now = scores[name] = float(report["scores"]["all"])
        rows.append(f"| {name} | {percent(before)} | {percent(now)} |")
        MODELS.mkdir(exist_ok=True)
        path.write_bytes(content)
    if not rows:
        return

    record = {"revision": revision, "scores": dict(sorted(scores.items()))}
    RECORD.write_text(json.dumps(record, indent=2) + "\n")
    print(f"From [{REPOSITORY}]({HUB}/{REPOSITORY}/tree/{revision}) at `{revision[:7]}`.\n")
    print("| Model | Score before | Score now |\n| --- | --- | --- |")
    print("\n".join(rows))


if __name__ == "__main__":
    main()
