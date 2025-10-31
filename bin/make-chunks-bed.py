#!/usr/bin/env python3
"""
make_chunks_bed.py
------------------
Generate a BED file with fixed-size genomic chunks (in kilobases)
from a TSV file containing chromosome sizes.

Input TSV format (no header):
    <chromosome>\t<length>

Example usage:
    python make_chunks_bed.py --input chrom.sizes --kb 50 --output chunks_50kb.bed
"""

import argparse

def make_chunks(tsv_path: str, chunk_kb: float, out_path: str, keep_remainder: bool):
    chunk_size = int(chunk_kb * 1000)

    with open(tsv_path) as f, open(out_path, "w") as out:
        for line in f:
            if not line.strip() or line.startswith("#"):
                continue
            chrom, length_str = line.strip().split()[:2]
            length = int(length_str)

            start = 0
            while start + chunk_size <= length:
                end = start + chunk_size
                out.write(f"{chrom}\t{start}\t{end}\n")
                start = end

            # optional remainder
            if keep_remainder and start < length:
                out.write(f"{chrom}\t{start}\t{length}\n")

def main():
    parser = argparse.ArgumentParser(
        description="Create a BED file with fixed-size chunks from chromosome sizes TSV."
    )
    parser.add_argument(
        "--input", "-i", required=True,
        help="Path to TSV file with chromosome sizes (e.g. chrom.sizes)."
    )
    parser.add_argument(
        "--kb", "-k", type=float, required=True,
        help="Chunk size in kilobases (e.g. 50 for 50kb chunks)."
    )
    parser.add_argument(
        "--output", "-o", required=True,
        help="Output BED file path."
    )
    parser.add_argument(
        "--keep-remainder", "-r", action="store_true",
        help="Include the last partial chunk if chromosome length is not divisible by chunk size."
    )

    args = parser.parse_args()
    make_chunks(args.input, args.kb, args.output, args.keep_remainder)
    print(f"BED file written to {args.output}")

if __name__ == "__main__":
    main()
