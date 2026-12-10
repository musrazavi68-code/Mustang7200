#!/usr/bin/env python3
"""Classify Flutter analyzer/test failures without mutating application code."""
from __future__ import annotations

import argparse
import os
import re
from pathlib import Path

ANSI = re.compile(r"\x1b\[[0-9;]*m")
ANALYZER = re.compile(
    r"error\s*[•-]\s*(.*?)\s*[•-]\s*([^\s]+\.dart:\d+:\d+)\s*[•-]\s*([a-z_]+)",
    re.IGNORECASE,
)
TEST_FAILURE = re.compile(r"❌\s+(.+?\.dart):\s*(.*?)\s*\(failed\)")
EXPECTED = re.compile(r"Expected:\s*(.*)")
ACTUAL = re.compile(r"Actual:\s*(.*)")
NETWORK = re.compile(r"429|Too Many Requests|temporarily unavailable|Could not (?:GET|resolve)", re.I)


def classify_log(content: str, label: str = "Flutter diagnostics") -> list[str]:
    lines = ANSI.sub("", content).splitlines()
    findings: list[str] = []
    seen: set[str] = set()

    for index, line in enumerate(lines):
        match = ANALYZER.search(line)
        if match:
            message, location, code = match.groups()
            kind = "missing declaration/import" if code == "undefined_method" else "Dart analyzer error"
            item = f"- **{kind}** at `{location}` (`{code}`): {message.strip()}"
            if item not in seen:
                findings.append(item)
                seen.add(item)

        failure = TEST_FAILURE.search(line)
        if failure:
            path, test_name = failure.groups()
            expected = actual = None
            for following in lines[index + 1:index + 5]:
                exp = EXPECTED.search(following)
                act = ACTUAL.search(following)
                if exp:
                    expected = exp.group(1).strip()
                if act:
                    actual = act.group(1).strip()
            detail = f" — expected `{expected}`, received `{actual}`" if expected is not None and actual is not None else ""
            item = f"- **Test assertion mismatch** in `{path}`: {test_name.strip()}{detail}. Review the rule and assertion; do not rewrite expected values automatically."
            if item not in seen:
                findings.append(item)
                seen.add(item)

    if NETWORK.search(content):
        item = "- **Repository/network failure** detected (rate limit, temporary outage, or dependency fetch). Retry/backoff is appropriate; do not modify application logic."
        if item not in seen:
            findings.append(item)
            seen.add(item)

    if not findings:
        findings.append("- No recognized analyzer/test/network signature found. Inspect the attached raw log; no automatic source change was attempted.")
    return [f"### {label}", *findings]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("logs", nargs="+", help="Log files to inspect")
    parser.add_argument("--label", default="Flutter failure triage")
    args = parser.parse_args()
    contents = []
    for name in args.logs:
        path = Path(name)
        if path.is_file():
            contents.append(path.read_text(encoding="utf-8", errors="replace"))
        else:
            contents.append(f"Missing diagnostic log: {name}")
    report = "\n".join(classify_log("\n".join(contents), args.label))
    print(report)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as stream:
            stream.write("\n" + report + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
