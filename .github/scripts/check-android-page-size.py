"""Check the ELF load segments of 64-bit Android libraries in a universal APK."""

import argparse
import struct
import zipfile

PAGE_SIZE = 16 * 1024
ABIS = {"arm64-v8a", "x86_64"}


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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk")
    args = parser.parse_args()
    seen = set()
    errors = []
    with zipfile.ZipFile(args.apk) as apk:
        for entry in apk.infolist():
            parts = entry.filename.split("/")
            if len(parts) != 3 or parts[0] != "lib" or parts[1] not in ABIS:
                continue
            if not parts[2].endswith(".so"):
                continue
            seen.add(parts[1])
            try:
                with apk.open(entry) as library:
                    check_library(library)
            except (ValueError, struct.error) as error:
                errors.append(f"{entry.filename}: {error}")

    if missing := ABIS - seen:
        errors.append("Missing Android libraries for " + ", ".join(sorted(missing)))
    if errors:
        raise SystemExit("\n".join(errors))
    print("All 64-bit Android libraries support 16 KiB page alignment.")


if __name__ == "__main__":
    main()
