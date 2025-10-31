#!/usr/bin/env python3
import sys
import gzip

if len(sys.argv) != 4:
    print("Usage: filter_intervals_by_pgs.py <pgs_file.txt.gz> <intervals.bed> <output.bed>", file=sys.stderr)
    sys.exit(2)

pgs_file, bed_file, out_file = sys.argv[1:4]

# --- Step 1: Read header and collect variants ---
pgs_positions = {}
chr_col = pos_col = None
header_found = False

with gzip.open(pgs_file, "rt") as f:
    for line in f:
        line = line.strip()
        if not line or line.startswith("#"):
            continue

        if not header_found:
            # First non-comment line = header
            header = line.split("\t")
            try:
                chr_col = header.index("chr_name")
                pos_col = header.index("chr_position")
            except ValueError:
                print("❌ Error: 'chr_name' or 'chr_position' column not found in header.", file=sys.stderr)
                sys.exit(2)
            header_found = True
            continue

        fields = line.split("\t")
        if len(fields) <= max(chr_col, pos_col):
            continue

        chrom = fields[chr_col]
        try:
            pos = int(fields[pos_col])
        except ValueError:
            continue

        pgs_positions.setdefault(chrom, set()).add(pos)

if not pgs_positions:
    print("⚠️  No variants read from PGS file.", file=sys.stderr)
    sys.exit(1)

# --- Step 2: Filter BED intervals ---
kept = 0
with open(bed_file, "r") as bed, open(out_file, "w") as out:
    for line in bed:
        if not line.strip() or line.startswith("#"):
            continue
        fields = line.strip().split()
        if len(fields) < 3:
            continue

        chrom, start, end = fields[0], int(fields[1]), int(fields[2])

        if chrom not in pgs_positions:
            continue

        # check for any variant in interval
        if any(start <= pos <= end for pos in pgs_positions[chrom]):
            out.write(line)
            kept += 1

print(f"✅ Wrote {kept} intervals with ≥1 variant to {out_file}")
