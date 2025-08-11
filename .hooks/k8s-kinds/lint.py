#!/usr/bin/env python3
import sys
import yaml
from pathlib import Path

disallowed_kinds = ["Secret", "Endpoints"]


def check_for_secrets(file_path):
    try:
        with open(file_path, "r") as f:
            docs = list(yaml.safe_load_all(f))
            for doc in docs:
                if isinstance(doc, dict) and doc.get("kind") in disallowed_kinds:
                    print(f"❌ Found '{doc['kind']}' kind in {file_path}")
                    return True
    except Exception as e:
        print(f"⚠️ Skipping {file_path} due to error: {e}")
    return False


def main():
    has_secret = False
    for file in sys.argv[1:]:
        if Path(file).suffix in [".yml", ".yaml"]:
            if check_for_secrets(file):
                has_secret = True
    if has_secret:
        print("🚫 Commit blocked due to Kubernetes Secret(s) in YAML manifest.")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
