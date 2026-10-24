#!/usr/bin/env python3
import argparse
import re
import sys
from pathlib import Path
from typing import Any

import yaml


class SafeDict(dict):
    def __init__(self, data: dict[str, Any] | None = None, prefix: str = ""):
        super().__init__()
        self._prefix = f"{prefix}/" if prefix else ""
        if data:
            for k, v in data.items():
                val = "" if v is None else v
                if isinstance(val, dict):
                    val = SafeDict(val, prefix)
                self[k] = val
                if self._prefix and k.startswith(self._prefix):
                    short_key = k[len(self._prefix) :]
                    self[short_key] = val
                    self[short_key.replace("-", "_")] = val
                self[k.replace("-", "_").replace("/", "_").replace(".", "_")] = val

    def __getitem__(self, key: str) -> Any:
        if key in self.keys():
            return super().__getitem__(key)
        return ""

    def __getattr__(self, name: str) -> Any:
        return self[name]


def eval_expr(expr: str, context: dict[str, Any]) -> bool:
    return bool(eval(expr, {"__builtins__": {}, **context}))


def get_matching_rules(
    rules_cfg: dict[str, Any], api_version: str, kind: str
) -> list[dict[str, Any]]:
    matched: list[dict[str, Any]] = []
    for api_key in ("*", api_version):
        api_block = rules_cfg.get(api_key)
        if not isinstance(api_block, dict):
            continue
        for kind_key in ("*", kind):
            rule_block = api_block.get(kind_key)
            if isinstance(rule_block, dict):
                matched.append(rule_block)
    return matched


def check_doc(doc: dict[str, Any], config: dict[str, Any]) -> list[str]:
    prefix = config.get("prefix", "dev.schnelle.kub")
    rules_cfg = config.get("rules", {})

    api_version = str(doc.get("apiVersion", ""))
    kind = str(doc.get("kind", ""))
    raw_meta = doc.get("metadata") or {}
    raw_labels = raw_meta.get("labels") or {}
    raw_annotations = raw_meta.get("annotations") or {}
    name = raw_meta.get("name", "<unnamed>")

    matched_rules = get_matching_rules(rules_cfg, api_version, kind)
    if not matched_rules:
        return []

    context = {
        "doc": SafeDict(doc, prefix),
        "metadata": SafeDict(raw_meta, prefix),
        "spec": SafeDict(doc.get("spec") or {}, prefix),
        "labels": SafeDict(raw_labels, prefix),
        "annotations": SafeDict(raw_annotations, prefix),
        "raw_labels": raw_labels,
        "raw_annotations": raw_annotations,
        "kind": kind,
        "apiVersion": api_version,
        "re_match": lambda pattern, val: bool(re.match(pattern, str(val))),
        "all": all,
        "any": any,
        "len": len,
        "str": str,
        "int": int,
        "bool": bool,
    }

    errors: list[str] = []

    for rule in matched_rules:
        skip_exprs = rule.get("skip") or []
        if any(eval_expr(expr, context) for expr in skip_exprs):
            continue

        for need in rule.get("needs") or []:
            if isinstance(need, str):
                expr = need
                msg = f"{kind} '{name}' failed requirement: `{expr}`"
            else:
                expr = need["expr"]
                msg = f"{kind} '{name}': {need.get('msg', f'failed `{expr}`')}"

            try:
                if not eval_expr(expr, context):
                    errors.append(msg)
            except Exception as e:
                errors.append(f"{kind} '{name}': error evaluating `{expr}`: {e}")

    return errors


def check_file(file_path: Path, config: dict[str, Any]) -> bool:
    if file_path.suffix not in {".yml", ".yaml"}:
        return True

    errors: list[str] = []
    try:
        with file_path.open("r", encoding="utf-8") as f:
            for doc in yaml.safe_load_all(f):
                if doc is None:
                    continue
                if isinstance(doc, dict):
                    errors.extend(check_doc(doc, config))
                else:
                    errors.append("Document is not a valid YAML mapping")
    except Exception as e:
        errors.append(f"Failed to parse YAML: {e}")

    if not errors:
        return True

    print("---------------------")
    print(f"❌ {file_path}:")
    for err in errors:
        print(f"  - {err}")

    return False


def main() -> int:
    parser = argparse.ArgumentParser(description="Rule-based Kubernetes YAML linter")
    parser.add_argument(
        "-c", "--config", required=True, help="Path to YAML rules configuration"
    )
    parser.add_argument("paths", nargs="+", help="Files or directories to check")
    args = parser.parse_args()

    config_path = Path(args.config).resolve()
    with config_path.open("r", encoding="utf-8") as f:
        config = yaml.safe_load(f) or {}

    all_valid = True
    seen_files: set[Path] = {config_path}

    for raw_path in args.paths:
        p = Path(raw_path)
        files = sorted(p.rglob("*")) if p.is_dir() else [p]
        for file_path in files:
            if not file_path.is_file() or file_path.suffix not in {".yml", ".yaml"}:
                continue
            resolved = file_path.resolve()
            if resolved in seen_files:
                continue
            seen_files.add(resolved)
            all_valid &= check_file(file_path, config)

    return 0 if all_valid else 1


if __name__ == "__main__":
    sys.exit(main())
