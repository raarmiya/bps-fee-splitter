#!/usr/bin/env python3
"""Static sanity checks for the splitter source before solc runs."""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "src" / "FeeSplitter.sol"
REQUIRED = (
    "function split(",
    "function shares(",
    "function previewSplit(",
    "function setShares(",
    "function transferOwnership(",
)


def check(text: str) -> list[str]:
    problems: list[str] = []
    if "pragma solidity ^0.8.20;" not in text:
        problems.append("missing pragma ^0.8.20")
    if re.search(r"^\s*import\b", text, re.MULTILINE):
        problems.append("imports are not allowed")
    if "BPS_DENOMINATOR = 10_000" not in text:
        problems.append("basis point denominator changed")
    for needle in REQUIRED:
        if needle not in text:
            problems.append(f"missing {needle.strip()}")
    if text.count("contract FeeSplitter") != 1:
        problems.append("expected exactly one FeeSplitter contract")
    return problems


def main() -> int:
    text = SOURCE.read_text(encoding="utf-8")
    problems = check(text)
    if problems:
        for problem in problems:
            print(f"error: {problem}", file=sys.stderr)
        return 1
    print(f"ok: {SOURCE.relative_to(ROOT)} passed {len(REQUIRED)} signature checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
