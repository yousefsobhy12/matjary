#!/usr/bin/env python3
"""Upload Matjary seed images to the Supabase Storage `product-images` bucket.

Reads supabase/seed-images.json, which maps every storage path used by
supabase/seed.sql to its source image URL, downloads each source image, and
uploads it to:

    {SUPABASE_URL}/storage/v1/object/product-images/{storage_path}

with `x-upsert: true`, so re-running the script simply overwrites the same
objects instead of failing or duplicating them.

Configuration comes from environment variables only:

    SUPABASE_URL                e.g. https://<project-ref>.supabase.co
    SUPABASE_SERVICE_ROLE_KEY   service-role key (server-side only)

The service-role key must NEVER be committed to git, pasted into the app, or
shared. Set it only in your local shell session, run the script, then close
the terminal (or unset it).

PowerShell usage (from the repo root, key set locally for this session only):

    $env:SUPABASE_URL = "https://<project-ref>.supabase.co"
    $env:SUPABASE_SERVICE_ROLE_KEY = "<paste-service-role-key-here>"
    python scripts/upload_product_images.py --dry-run   # list only, no upload
    python scripts/upload_product_images.py             # download + upload
    Remove-Item Env:SUPABASE_SERVICE_ROLE_KEY           # clear it afterwards

Options:
    --dry-run           Print what would be uploaded; download/upload nothing.
    --manifest PATH     Manifest to read (default: supabase/seed-images.json,
                        resolved relative to the repo root).

Python standard library only; no packages to install.
"""

import argparse
import json
import mimetypes
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

BUCKET = "product-images"
REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_MANIFEST = REPO_ROOT / "supabase" / "seed-images.json"
TIMEOUT_SECONDS = 60


def parse_args():
    parser = argparse.ArgumentParser(
        description="Upload seed images to Supabase Storage "
                    f"(bucket: {BUCKET}).")
    parser.add_argument(
        "--dry-run", action="store_true",
        help="list the planned uploads without downloading or uploading")
    parser.add_argument(
        "--manifest", type=Path, default=DEFAULT_MANIFEST,
        help="path to seed-images.json "
             f"(default: {DEFAULT_MANIFEST})")
    return parser.parse_args()


def load_manifest(path):
    try:
        raw = path.read_text(encoding="utf-8")
    except OSError as exc:
        sys.exit(f"error: cannot read manifest {path}: {exc}")
    try:
        manifest = json.loads(raw)
    except json.JSONDecodeError as exc:
        sys.exit(f"error: manifest {path} is not valid JSON: {exc}")
    if not isinstance(manifest, dict) or not manifest:
        sys.exit(f"error: manifest {path} must be a non-empty JSON object "
                 "mapping storage paths to source URLs")
    for storage_path, source_url in manifest.items():
        if not isinstance(storage_path, str) or not isinstance(source_url, str):
            sys.exit("error: manifest entries must map string storage paths "
                     f"to string URLs, got: {storage_path!r}: {source_url!r}")
    return manifest


def content_type_for(storage_path):
    guessed, _ = mimetypes.guess_type(storage_path)
    return guessed or "application/octet-stream"


def download(source_url):
    request = urllib.request.Request(
        source_url, headers={"User-Agent": "matjary-seed-uploader/1.0"})
    with urllib.request.urlopen(request, timeout=TIMEOUT_SECONDS) as response:
        return response.read()


def upload(supabase_url, service_role_key, storage_path, data):
    # URL-encode each path segment so spaces/apostrophes/etc. stay valid,
    # while keeping the "/" folder separators intact.
    encoded_path = "/".join(
        urllib.parse.quote(segment, safe="")
        for segment in storage_path.split("/"))
    url = (f"{supabase_url.rstrip('/')}/storage/v1/object/"
           f"{BUCKET}/{encoded_path}")
    request = urllib.request.Request(url, data=data, method="POST", headers={
        "Authorization": f"Bearer {service_role_key}",
        "apikey": service_role_key,
        "Content-Type": content_type_for(storage_path),
        "x-upsert": "true",
    })
    with urllib.request.urlopen(request, timeout=TIMEOUT_SECONDS) as response:
        response.read()  # drain the body so the connection closes cleanly


def describe_error(exc):
    if isinstance(exc, urllib.error.HTTPError):
        detail = ""
        try:
            detail = exc.read().decode("utf-8", "replace").strip()
        except Exception:
            pass
        message = f"HTTP {exc.code} {exc.reason}"
        return f"{message}: {detail}" if detail else message
    return str(exc)


def main():
    args = parse_args()
    manifest = load_manifest(args.manifest)
    entries = sorted(manifest.items())

    if args.dry_run:
        print(f"Dry run: {len(entries)} image(s) would be uploaded "
              f"to bucket '{BUCKET}':")
        for storage_path, source_url in entries:
            print(f"  {storage_path}  <-  {source_url}")
        print("Dry run complete; nothing was downloaded or uploaded.")
        return 0

    supabase_url = os.environ.get("SUPABASE_URL", "").strip()
    service_role_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    missing = [name for name, value in (
        ("SUPABASE_URL", supabase_url),
        ("SUPABASE_SERVICE_ROLE_KEY", service_role_key),
    ) if not value]
    if missing:
        print("error: missing required environment variable(s): "
              + ", ".join(missing), file=sys.stderr)
        print("Set them in your local shell session first (never commit the "
              "service-role key). See the header of this script for "
              "PowerShell usage.", file=sys.stderr)
        return 2

    print(f"Uploading {len(entries)} image(s) to bucket '{BUCKET}' ...")
    failures = []
    for index, (storage_path, source_url) in enumerate(entries, start=1):
        print(f"[{index}/{len(entries)}] {storage_path}")
        try:
            data = download(source_url)
            if not data:
                raise ValueError("downloaded file is empty")
            upload(supabase_url, service_role_key, storage_path, data)
        except Exception as exc:  # keep going; report every failure at the end
            failures.append((storage_path, describe_error(exc)))
            print(f"    FAILED: {describe_error(exc)}")

    succeeded = len(entries) - len(failures)
    print(f"Done: {succeeded}/{len(entries)} uploaded, "
          f"{len(failures)} failed.")
    if failures:
        print("Failed uploads:", file=sys.stderr)
        for storage_path, reason in failures:
            print(f"  {storage_path}: {reason}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
