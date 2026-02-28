#!/usr/bin/env python3
from os.path import isdir, isfile
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import yaml

override_annotation = "dev.schnelle.kub/override-lint"

forbidden_kind_matchers = [
    {"apiVersion": "v1", "kind": "Secret"},
    {"apiVersion": "v1", "kind": "Endpoints"},
]

argocd_app_matchers = {
    "apiVersion": "argoproj.io/v1alpha1",
    "kind": "Application",
}


def check_matchers(doc: dict[str, Any], matchers: list[dict[str, str]]) -> bool:
    for matcher in matchers:
        if all(doc.get(k) == v for k, v in matcher.items()):
            return True
    return False


@dataclass(frozen=True)
class Result:
    valid: bool
    message: str | None

    @classmethod
    def valid_result(cls) -> "Result":
        return cls(valid=True, message=None)

    @classmethod
    def invalid_result(cls, message: str) -> "Result":
        return cls(valid=False, message=message)


def check_argocd_app_rules(doc: dict[str, Any]) -> Result:
    if not check_matchers(doc, [argocd_app_matchers]):
        return Result.valid_result()

    spec = doc["spec"]
    metadata = doc["metadata"]
    name = metadata["name"]
    namespace = metadata.get("namespace")
    labels = metadata.get("labels")

    source_list = spec.get("sources")
    if source_list and len(source_list) == 1:
        return Result.invalid_result(
            f"Application {name} should not have its source declared as the only entry in the sources list. Use `source:` instead!"
        )

    if not labels or not labels.get("dev.schnelle.kub/type"):
        return Result.invalid_result(
            f"Application {name} needs to have the `dev.schnelle.kub/type` label set."
        )

    if not namespace or namespace != "argocd":
        return Result.invalid_result(
            f"Application {name} must be in the 'argocd' namespace."
        )

    return Result.valid_result()


def check_doc(doc: dict[str, Any]) -> Result:
    for matcher in forbidden_kind_matchers:
        if all(doc.get(k) == v for k, v in matcher.items()):
            print(doc.get("metadata", {}).get("annotations", {}))
            if (
                doc.get("metadata", {}).get("annotations", {}).get(override_annotation)
                is None
            ):
                return Result.invalid_result(
                    f"Disallowed kind found: {doc['kind']} with apiVersion {doc['apiVersion']}"
                )

    argocd_check_result = check_argocd_app_rules(doc)
    if not argocd_check_result.valid:
        return argocd_check_result

    return Result.valid_result()


def check_file(file_path: str) -> bool:
    if Path(file_path).suffix not in [".yml", ".yaml"]:
        return True

    results: set[Result] = set()
    try:
        with open(file_path, "r") as f:
            for doc in list(yaml.safe_load_all(f)):
                if isinstance(doc, dict):
                    results.add(check_doc(doc))
                else:
                    results.add(
                        Result.invalid_result("Document is not a valid YAML mapping")
                    )
    except Exception as e:
        results.add(Result.invalid_result(f"Failed to parse YAML: {str(e)}"))

    if all(res.valid for res in results):
        return True

    print("---------------------")
    print(f"❌ {file_path}:")

    for result in results:
        if result.valid:
            continue

        print(f"  - {result.message}")

    return False


def check_directory(directory_path: str) -> bool:
    all_valid = True
    for file in Path(directory_path).rglob("*"):
        if isfile(file):
            all_valid &= check_file(str(file))
        elif file.is_dir():
            all_valid &= check_directory(str(file))
        else:
            raise ValueError(f"Unknown file type: {file}")
    return all_valid


def main():
    all_valid = True
    for file in sys.argv[1:]:
        if isdir(file):
            all_valid &= check_directory(file)
        elif isfile(file):
            all_valid &= check_file(file)

    return 0 if all_valid else 1


if __name__ == "__main__":
    sys.exit(main())
