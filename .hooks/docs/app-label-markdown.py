#!/usr/bin/env python3
import argparse
import json
import subprocess
import sys
from pathlib import Path
from typing import Any

import yaml

ARGOCD_MATCHERS = [
    {"apiVersion": "argoproj.io/v1alpha1", "kind": "Application"},
    {"apiVersion": "argoproj.io/v1alpha1", "kind": "ApplicationSet"},
]


def is_argocd_resource(doc: dict[str, Any]) -> bool:
    return any(
        all(doc.get(k) == v for k, v in matcher.items()) for matcher in ARGOCD_MATCHERS
    )


def extract_prefixed(mapping: dict[str, Any] | None, prefix: str) -> dict[str, str]:
    result: dict[str, str] = {}
    full_prefix = f"{prefix.rstrip('/')}/"
    for k, v in (mapping or {}).items():
        if k.startswith(full_prefix):
            short_key = k[len(full_prefix) :]
            val = "" if v is None else str(v).strip()
            result[short_key] = val
            result[short_key.replace("-", "_")] = val
    return result


def extract_app(
    doc: dict[str, Any], file_path: Path, prefix: str, skip_annotation: str
) -> dict[str, Any] | None:
    if not is_argocd_resource(doc):
        return None

    metadata = doc.get("metadata") or {}
    raw_labels = metadata.get("labels") or {}
    raw_annotations = metadata.get("annotations") or {}

    if str(raw_annotations.get(skip_annotation, "")).strip().lower() == "true":
        return None

    labels = extract_prefixed(raw_labels, prefix)
    annotations = extract_prefixed(raw_annotations, prefix)

    return {
        "name": metadata.get("name", "<unnamed>"),
        "kind": doc.get("kind", "Application"),
        "namespace": metadata.get("namespace", "default"),
        "labels": labels,
        "annotations": annotations,
        "meta": {**annotations, **labels},
        "spec": doc.get("spec") or {},
        "file_path": file_path.as_posix(),
    }


def scan_paths(
    paths: list[str], prefix: str, skip_annotation: str
) -> list[dict[str, Any]]:
    apps: list[dict[str, Any]] = []
    seen_files: set[Path] = set()

    for raw_path in paths:
        p = Path(raw_path)
        files = sorted(p.rglob("*")) if p.is_dir() else [p]

        for file_path in files:
            if not file_path.is_file() or file_path.suffix not in {".yml", ".yaml"}:
                continue

            resolved = file_path.resolve()
            if resolved in seen_files:
                continue
            seen_files.add(resolved)

            try:
                with file_path.open("r", encoding="utf-8") as f:
                    for doc in yaml.safe_load_all(f):
                        if isinstance(doc, dict):
                            entry = extract_app(doc, file_path, prefix, skip_annotation)
                            if entry:
                                apps.append(entry)
            except Exception as e:
                print(f"Warning: Failed to parse {file_path}: {e}", file=sys.stderr)

    apps.sort(key=lambda a: (a["labels"].get("owner", ""), a["name"]))
    return apps


def render_with_gomplate(apps: list[dict[str, Any]], template_path: Path) -> str:
    payload = json.dumps({"apps": apps})
    cmd = ["gomplate", "-f", str(template_path), "-c", ".=stdin:///in.json"]
    res = subprocess.run(cmd, input=payload, text=True, capture_output=True, check=True)
    return res.stdout


def render_with_jinja(apps: list[dict[str, Any]], template_path: Path) -> str:
    from jinja2 import Environment, FileSystemLoader

    env = Environment(
        loader=FileSystemLoader(str(template_path.parent)),
        keep_trailing_newline=True,
    )
    template = env.get_template(template_path.name)
    return template.render(apps=apps)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Collect prefixed ArgoCD labels/annotations and render a Markdown catalog."
    )
    parser.add_argument("paths", nargs="+", help="Directories or files to scan")
    parser.add_argument(
        "--prefix",
        default="dev.schnelle.kub",
        help="Label/annotation prefix to extract (default: dev.schnelle.kub)",
    )
    parser.add_argument(
        "--skip-annotation",
        default="dev.schnelle.kub/skip-catalog",
        help="Annotation key that skips an application when set to 'true'",
    )
    parser.add_argument(
        "-t", "--template", required=True, help="Path to template file (.gotmpl or .j2)"
    )
    parser.add_argument(
        "-o", "--output", required=True, help="Output Markdown file path"
    )
    parser.add_argument(
        "--engine",
        choices=["gomplate", "jinja2"],
        default="jinja2",
        help="Template engine to use (default: jinja2)",
    )
    args = parser.parse_args()

    apps = scan_paths(args.paths, args.prefix, args.skip_annotation)
    template_path = Path(args.template)
    output_path = Path(args.output)

    rendered = (
        render_with_gomplate(apps, template_path)
        if args.engine == "gomplate"
        else render_with_jinja(apps, template_path)
    )

    if output_path.exists() and output_path.read_text(encoding="utf-8") == rendered:
        return 0

    output_path.write_text(rendered, encoding="utf-8")
    print(f"Updated {output_path} ({len(apps)} applications).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
