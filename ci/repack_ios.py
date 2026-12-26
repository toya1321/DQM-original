"""Export the iOS game pack and install it in a reusable unsigned IPA."""

import argparse
from copy import copy
from pathlib import Path
import re
from shutil import copyfileobj
import struct
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import BadZipFile, ZipFile


PROJECT = Path(__file__).resolve().parents[1]
APP = "Payload/Kirieda.app/"
GAME_PACK = APP + "Kirieda.pck"
PACK_HEADER = struct.Struct("<4sIIII")


def pack_header(stream):
    prefix = stream.read(PACK_HEADER.size)
    if len(prefix) != PACK_HEADER.size:
        raise ValueError("The Godot game pack header is incomplete.")
    magic, format_version, major, minor, patch = PACK_HEADER.unpack(prefix)
    if magic != b"GDPC":
        raise ValueError("The app does not contain a Godot game pack.")
    return format_version, (major, minor, patch)


def repack(base: Path, output: Path, godot: str) -> None:
    if base.resolve() == output.resolve():
        raise ValueError("Choose an output path distinct from the base IPA.")

    with ZipFile(base) as original:
        members = original.namelist()
        if members.count(GAME_PACK) != 1 or APP + "Info.plist" not in members:
            raise ValueError("The base IPA must contain the Kirieda app and its game pack.")
        if any(name.startswith(APP + "_CodeSignature/") for name in members):
            raise ValueError("Provide an unsigned IPA from the native workflow.")
        with original.open(GAME_PACK) as old_pack:
            expected_header = pack_header(old_pack)

        engine_version = subprocess.check_output([godot, "--version"], text=True).strip()
        version = re.match(r"^(\d+)\.(\d+)(?:\.(\d+))?\.", engine_version)
        if version is None or tuple(int(part or 0) for part in version.groups()) != expected_header[1]:
            expected_version = ".".join(map(str, expected_header[1]))
            raise ValueError(f"The base IPA needs Godot {expected_version}; found {engine_version}.")

        subprocess.run([sys.executable, str(PROJECT / "ci/fetch_models.py")], check=True)
        output.parent.mkdir(parents=True, exist_ok=True)
        with TemporaryDirectory(dir=output.parent) as staging:
            stage = Path(staging).resolve()
            pack = stage / "Kirieda.pck"
            subprocess.run(
                [godot, "--headless", "--path", str(PROJECT), "--export-pack", "iOS", str(pack)],
                check=True,
            )
            with pack.open("rb") as new_pack:
                if pack_header(new_pack) != expected_header:
                    raise ValueError("The exported game pack is incompatible with the base IPA.")

            result = stage / "repacked.ipa"
            with ZipFile(result, "w") as updated:
                updated.comment = original.comment
                for member in original.infolist():
                    archive_entry = copy(member)
                    if member.filename == GAME_PACK:
                        archive_entry.file_size = pack.stat().st_size
                        source = pack.open("rb")
                    else:
                        source = original.open(member)
                    with source, updated.open(archive_entry, "w") as destination:
                        copyfileobj(source, destination)
            with ZipFile(result) as archive:
                invalid = archive.testzip()
                if invalid:
                    raise ValueError(f"The repacked IPA failed its archive check at {invalid}.")
            result.replace(output)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base_ipa", type=Path)
    parser.add_argument("--godot", default="godot", help="Path to the matching Godot editor")
    parser.add_argument("--output", type=Path, default=PROJECT / "dist/DQM_Original.ipa")
    args = parser.parse_args()
    try:
        repack(args.base_ipa, args.output, args.godot)
    except (BadZipFile, OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"{error}\n")
    print(args.output)


if __name__ == "__main__":
    main()
