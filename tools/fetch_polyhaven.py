#!/usr/bin/env python3
"""Fetch Poly Haven models (CC0) at 1k into assets/models/polyhaven/<id>/ and list their credits.

    python3 tools/fetch_polyhaven.py <id> [<id> ...]

Each model's glTF and the files it includes (its .bin, its textures) are written at the paths the glTF names, the same
layout the pub's models use (PubKit.MODEL_DIR). A line per model is printed for assets/CREDITS.md (author from the API).
Nothing is run from the download: it is data (a glTF, a buffer, JPEGs) that Godot imports.
"""
import json
import os
import sys
import urllib.request

API = "https://api.polyhaven.com"
ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "polyhaven")


UA = {"User-Agent": "dysnomia-asset-fetch/1.0"}


def get_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
        return json.load(r)


def save(url, path):
    if os.path.exists(path):
        return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r, open(path, "wb") as f:
        f.write(r.read())


def safe_rel(rel):
    rel = os.path.normpath(rel)
    if rel.startswith("..") or os.path.isabs(rel):
        raise ValueError("unsafe path in the API's listing: %r" % rel)
    return rel


def fetch(model_id):
    files = get_json("%s/files/%s" % (API, model_id))
    g = files["gltf"]["1k"]["gltf"]
    out = os.path.join(ROOT, model_id)
    save(g["url"], os.path.join(out, "%s_1k.gltf" % model_id))
    for rel, inc in g.get("include", {}).items():
        save(inc["url"], os.path.join(out, safe_rel(rel)))
    info = get_json("%s/info/%s" % (API, model_id))
    authors = ", ".join(info.get("authors", {}).keys()) or "Poly Haven"
    print('- `%s` (model) — "%s" by %s, CC0, https://polyhaven.com/a/%s' % (model_id, info.get("name", model_id), authors, model_id))


if __name__ == "__main__":
    for mid in sys.argv[1:]:
        fetch(mid)
