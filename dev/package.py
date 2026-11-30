"""Build the HearKitty runtime ZIP from its shared manifest and asset references."""

import argparse
import hashlib
from pathlib import Path, PurePosixPath
import re
import tempfile
import zipfile


ROOT = Path(__file__).resolve().parents[1]
ADDON_ASSET = re.compile(r"""Interface\\+AddOns\\+HearKitty\\+([^"'\r\n]+)""")


def runtime_files():
    manifest = ROOT / "HearKitty.toc"
    manifest_text = manifest.read_text(encoding="utf-8-sig")
    relative = {"HearKitty.toc", "Readme.md", "VgerCore/Readme.md"}
    for line in manifest_text.splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            relative.add(line.partition(" [")[0].replace("\\", "/"))

    sources = [manifest_text]
    sources.extend(
        (ROOT / name).read_text(encoding="utf-8-sig")
        for name in relative
        if Path(name).suffix in {".lua", ".xml"}
    )
    for source in sources:
        for match in ADDON_ASSET.finditer(source):
            name = re.sub(r"\\+", "/", match[1]).strip()
            if not PurePosixPath(name).suffix:
                name += ".tga"
            relative.add(name)

    for name in relative:
        path = PurePosixPath(name)
        if path.is_absolute() or ".." in path.parts or not (ROOT / name).is_file():
            raise ValueError(f"Missing or invalid runtime file: {name}")
    return sorted(relative)


def build(destination):
    files = runtime_files()
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=destination.parent, suffix=".zip", delete=False) as handle:
        temporary = Path(handle.name)
    try:
        with zipfile.ZipFile(temporary, "w") as archive:
            for name in files:
                member = zipfile.ZipInfo(f"HearKitty/{name}")
                archive.writestr(member, (ROOT / name).read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
        with zipfile.ZipFile(temporary) as archive:
            if archive.namelist() != [f"HearKitty/{name}" for name in files] or archive.testzip():
                raise ValueError("Could not verify the runtime archive")
        temporary.replace(destination)
    finally:
        temporary.unlink(missing_ok=True)
    checksum = hashlib.sha256(destination.read_bytes()).hexdigest()
    print(f"{destination} ({len(files)} files)")
    print(f"SHA-256 {checksum}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    build(parser.parse_args().destination)
