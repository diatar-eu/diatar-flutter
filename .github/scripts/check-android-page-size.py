"""Check the ELF load segments of 64-bit Android libraries in an APK or Android App Bundle."""

import argparse
import os
import struct
import subprocess
import zipfile

PAGE_SIZE = 16 * 1024
ABIS = {"arm64-v8a", "x86_64"}
RUST_LIBRARIES = {
    "libirondash_engine_context_native.so",
    "libsuper_native_extensions.so",
}


def check_library(library):
    header = library.read(64)
    if header[:6] != b"\x7fELF\x02\x01":
        raise ValueError("expected a 64-bit little-endian ELF")
    program_headers = struct.unpack_from("<Q", header, 32)[0]
    entry_size, count = struct.unpack_from("<HH", header, 54)
    if entry_size < 56:
        raise ValueError("invalid ELF program header size")

    found_load = False
    library.seek(program_headers)
    for _ in range(count):
        kind, _, offset, address, _, _, _, alignment = struct.unpack_from(
            "<IIQQQQQQ", library.read(entry_size)
        )
        if kind != 1:  # PT_LOAD
            continue
        found_load = True
        if alignment < PAGE_SIZE or (address - offset) % PAGE_SIZE:
            raise ValueError(f"incompatible PT_LOAD segment (alignment {alignment:#x})")
    if not found_load:
        raise ValueError("no PT_LOAD segments")


def check_bundle_config(bundle):
    jar = os.environ.get("BUNDLETOOL_JAR")
    if not jar:
        raise SystemExit("Set BUNDLETOOL_JAR to the path to the standalone Bundletool JAR.")
    config = subprocess.check_output(
        ["java", "-jar", jar, "dump", "config", f"--bundle={bundle}"], text=True
    )
    if "PAGE_ALIGNMENT_16K" not in config:
        raise SystemExit("AAB does not request 16 KiB alignment in generated APKs.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package")
    args = parser.parse_args()
    is_bundle = args.package.lower().endswith(".aab")
    if is_bundle:
        check_bundle_config(args.package)
    expected = {(abi, library) for abi in ABIS for library in RUST_LIBRARIES}
    seen = set()
    errors = []
    with zipfile.ZipFile(args.package) as package:
        for entry in package.infolist():
            parts = entry.filename.split("/")
            if is_bundle and len(parts) == 4:
                parts = parts[1:]  # Bundles prefix each library path with its module.
            if len(parts) != 3 or parts[0] != "lib" or parts[1] not in ABIS:
                continue
            if not parts[2].endswith(".so"):
                continue
            seen.add((parts[1], parts[2]))
            try:
                with package.open(entry) as library:
                    check_library(library)
            except (ValueError, struct.error) as error:
                errors.append(f"{entry.filename}: {error}")

    for abi, name in sorted(expected - seen):
        errors.append(f"Missing {name} for {abi}")
    if errors:
        raise SystemExit("\n".join(errors))
    print("All 64-bit Android libraries support 16 KiB page alignment.")


if __name__ == "__main__":
    main()
