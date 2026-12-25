"""Package the exact addon folder as an installable WoW Forever release."""
from pathlib import Path
import argparse
import hashlib
import re
import zipfile

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "AgarthaHall"
TOC = ADDON / "AgarthaHall.toc"
SAFE_ROOT = {"AgarthaHall.toc", "README.txt"}
SAFE_MEDIA = {".tga", ".blp", ".png", ".ttf", ".otf", ".txt", ".wav"}

def make_release(tag: str | None = None) -> Path:
    toc = TOC.read_text(encoding="utf-8-sig")
    version = re.search(r"^## Version:\s*(\d+\.\d+\.\d+)\s*$", toc, re.M)
    if not version:
        raise ValueError("Missing semantic Version in AgarthaHall.toc")
    version = version.group(1)
    if tag and tag != "v" + version:
        raise ValueError(f"Tag {tag!r} must match addon version v{version}")
    if not re.search(r"^## Interface:\s*16001\s*$", toc, re.M):
        raise ValueError("Expected WoW Forever interface 16001; update packaging validation for a future client version.")
    core = (ADDON / "Core.lua").read_text(encoding="utf-8-sig")
    if not re.search(r'^A\.version\s*=\s*"' + re.escape(version) + r'"\s*$', core, re.M):
        raise ValueError("Core.lua and TOC versions do not match")
    files = set()
    for raw in toc.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        path = Path(line.replace("\\", "/"))
        if path.is_absolute() or ".." in path.parts or path.suffix != ".lua":
            raise ValueError(f"Unexpected TOC entry: {line}")
        if not (ADDON / path).is_file():
            raise ValueError(f"Missing TOC entry: {line}")
        files.add(ADDON / path)
    files.update(ADDON / name for name in SAFE_ROOT)
    for path in (ADDON / "Media").rglob("*"):
        if path.is_file() and not path.is_symlink() and path.suffix.lower() in SAFE_MEDIA:
            files.add(path)
    for path in files:
        if not path.is_file() or path.is_symlink() or not path.resolve().is_relative_to(ADDON.resolve()):
            raise ValueError(f"Unsafe package entry: {path}")
    out = ROOT / "dist" / f"AgarthaHall-{version}-forever.zip"
    out.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(out, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        for path in sorted(files):
            archive.write(path, path.relative_to(ROOT).as_posix())
    with zipfile.ZipFile(out) as archive:
        assert archive.testzip() is None
        assert all(name.startswith("AgarthaHall/") for name in archive.namelist())
        assert "AgarthaHall/AgarthaHall.toc" in archive.namelist()
    print(f"Created {out.name}: {out.stat().st_size} bytes")
    print(f"SHA-256: {hashlib.sha256(out.read_bytes()).hexdigest()}")
    return out

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--tag", help="Release tag in the form v0.5.2")
    args = parser.parse_args()
    make_release(args.tag)
