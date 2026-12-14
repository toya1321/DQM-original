"""Fetch the exact CC0 models used by the game."""
from hashlib import sha256
from pathlib import Path
from urllib.request import urlopen

KAYKIT = "https://raw.githubusercontent.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/672074b73ba276876a19e8816ecdc5241817ab47/addons/kaykit_character_pack_adventures/Characters/gltf/"
QUATERNIUS = "https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/e47a86cdc6a7c57ea8c8e515602953da2e24c50e/public/glb/"
KENNEY = "https://raw.githubusercontent.com/syuhei176/ai-game-assets/ebfd758dea8db5793c765cc72564efadb36a4ed0/models/environment/"

MODELS = {
    "traveler": (KAYKIT + "Rogue_Hooded.glb",
        "93e6e25213009952276d9cf34f5d96a243767334c66f280db0433ddfabb91545"),
    "frog": (QUATERNIUS + "easy_enemies_pack/Frog.glb",
        "92dc96c90e7228676f8c43dc7711ba5ed5505029ebb2f6d4ad198d9e35bdbfe0"),
    "wasp": (QUATERNIUS + "easy_enemies_pack/Wasp.glb",
        "050fe9f39c61f62c00691303fa44f85cbd6548d385f27d95011fa9936d2b48a3"),
    "fox": (QUATERNIUS + "animals_pack/Fox.glb",
        "1785e9ce836107276853a8a8183d7c6fa14e5befbd105d79be1fb7e38de9f446"),
    "wolf": (QUATERNIUS + "animals_pack/Wolf.glb",
        "8382f3d3b97e2338d2fd26190ddcc095d34d642d0e97105bda807ec87ccfd534"),
    "oak": (KENNEY + "tree_oak.glb",
        "d7fd8773674928c50c11b66d12c636d49bdcc15a8b1c7fbb98e6f63a3439a3f3"),
    "pine": (KENNEY + "tree_pine.glb",
        "60d8f352fa3659ed275e06cbddfecf8f92c8effe2977c2f2d7b29b6c9b582e46"),
    "rock": (KENNEY + "rock_large.glb",
        "6dd15390fd96501dcd1454765a17ba61dbbd8d47705dfe5149c8dd92b353ce25"),
}


def main() -> None:
    directory = Path(__file__).resolve().parent.parent / "assets" / "3d"
    directory.mkdir(parents=True, exist_ok=True)
    for name, (url, expected_digest) in MODELS.items():
        path = directory / f"{name}.glb"
        if path.is_file() and sha256(path.read_bytes()).hexdigest() == expected_digest:
            continue
        with urlopen(url, timeout=60) as response:
            data = response.read()
        if not data.startswith(b"glTF") or sha256(data).hexdigest() != expected_digest:
            raise RuntimeError(f"{name}: checksum mismatch")
        temporary = path.with_suffix(".tmp")
        temporary.write_bytes(data)
        temporary.replace(path)
        print(f"Fetched {path.name} ({len(data):,} bytes)")


if __name__ == "__main__":
    main()
