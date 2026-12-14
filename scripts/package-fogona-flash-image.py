#!/usr/bin/env python3
import argparse
import struct
from pathlib import Path


PAGE_SIZE_OFFSET = 36
KERNEL_SIZE_OFFSET = 8
RAMDISK_SIZE_OFFSET = 16


def align(value: int, page_size: int) -> int:
    return (value + page_size - 1) // page_size * page_size


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Replace the kernel in a Motorola Fogona boot image template"
    )
    parser.add_argument("kernel_gz")
    parser.add_argument("template")
    parser.add_argument("output")
    args = parser.parse_args()

    kernel = Path(args.kernel_gz).read_bytes()
    template = Path(args.template).read_bytes()
    if len(template) < 4096 or template[:8] != b"ANDROID!":
        raise SystemExit("invalid Android boot image template")

    page_size = struct.unpack_from("<I", template, PAGE_SIZE_OFFSET)[0]
    old_kernel_size = struct.unpack_from("<I", template, KERNEL_SIZE_OFFSET)[0]
    ramdisk_size = struct.unpack_from("<I", template, RAMDISK_SIZE_OFFSET)[0]
    if page_size not in (2048, 4096, 16384):
        raise SystemExit(f"unsupported boot page size: {page_size}")

    kernel_offset = page_size
    ramdisk_offset = page_size + align(old_kernel_size, page_size)
    if ramdisk_offset + ramdisk_size > len(template):
        raise SystemExit("boot template ramdisk range is outside the image")

    ramdisk = template[ramdisk_offset:ramdisk_offset + ramdisk_size]
    output = bytearray(template[:page_size])
    struct.pack_into("<I", output, KERNEL_SIZE_OFFSET, len(kernel))
    struct.pack_into("<I", output, RAMDISK_SIZE_OFFSET, len(ramdisk))

    output.extend(kernel)
    output.extend(b"\0" * (align(len(kernel), page_size) - len(kernel)))
    output.extend(ramdisk)
    output.extend(b"\0" * (align(len(ramdisk), page_size) - len(ramdisk)))

    Path(args.output).write_bytes(output)
    print(f"wrote {args.output}: kernel={len(kernel)} ramdisk={len(ramdisk)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
