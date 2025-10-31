process CREATE_CHUNKS {

  input:
    path chrom_sizes
    path score_file

  output:
    path "chunks_filtered.bed"

  """
  make-chunks-bed.py \
    --input ${chrom_sizes} \
    --kb ${params.chunk_size} \
    --keep-remainder \
    --output chunks.bed

  filter_intervals_by_pgs.py \
    ${score_file} \
    chunks.bed \
    chunks_filtered.bed

  """

}


process CALC_SCORES {
    tag "${chrom}_${start}_${end}"

    input:
    tuple val(chrom), val(start), val(end),
          path(vcf_file),
          path(vcf_file_tbi)         
    path(score_files)

    output:
    path "*.txt", optional: true, emit: scores
    path "*.info", optional: true, emit: infos

    """
    pgs-calc apply \
        --ref ${score_files.join(",")} \
        --out ${chrom}_${start}_${end}.scores.txt \
        --info ${chrom}_${start}_${end}.info \
        --genotypes ${params.genotypes_format} \
        --start ${start} --end ${end} \
        ${params.fix_strand_flips ? "--fix-strand-flips" : ""} \
        ${params.impute_missing ? "--impute-missing" : ""} \
        --min-r2 ${params.min_r2} \
        ${params.fast_mode ? "--fast-mode" : ""} \
        --no-ansi \
        ${vcf_file}
    """
}

process MERGE_CHUNKS_SCORES {

  publishDir params.output, mode: 'copy'

  input:
    path(score_chunks)

  output:
    path "${params.prefix}scores.txt"

  """
  pgs-calc merge-score \
    ${score_chunks} \
    --out ${params.prefix}scores.txt
  """

}

process MERGE_CHUNKS_INFOS {

  publishDir params.output, mode: 'copy'

  input:
    path(report_chunks)

  output:
    path "${params.prefix}scores.info"

  """
  pgs-calc merge-info \
    ${report_chunks} \
    --out ${params.prefix}scores.info
  """

}

process CREATE_HTML_REPORT {

  publishDir params.output, mode: 'copy'

  input:
    path(merged_score)
    path(merged_info)


  output:
    path "*.html"
    path "*.coverage.txt"

  """
  pgs-calc report \
    --data ${merged_score} \
    --info ${merged_info} \
    --out ${params.prefix}scores.html

  pgs-calc report \
    --data ${merged_score} \
    --info ${merged_info} \
    --template txt \
    --out ${params.prefix}scores.coverage.txt
  """

}

def extract_chrom(file) {
    def matcher = (file.name =~ /chr([0-9XYM]+)/)
    if (!matcher) {
        error "No chromosome found in filename: ${file.name}. Expected format: chr[0-9XYM]+"
    }
    return matcher[0][1]
}


workflow {

    chrom_file = Channel.fromPath(params.chrom)
    score_file = Channel.fromPath(params.score)

    // Step 1: Create chuns and filter BED intervals
    chunks = CREATE_CHUNKS(chrom_file, score_file)

    // Step 2: Split chunks into tuples (chrom, start, end)
    split_chunks = chunks
        .splitText()
        .filter { it && !it.startsWith("#") }
        .map { line ->
            def fields = line.split("\t")
            tuple(fields[0].trim(), fields[1].trim(), fields[2].trim())
        }

    // Step 3: Build file channels and extract chromosomes
    vcfs_ch = Channel
        .fromPath(params.genotypes)
        .map { f ->
            def chrom = extract_chrom(f)
            def tbi = file("${f}.tbi")
            if (!tbi.exists()) {
                error "No index file found for file ${f}."
            }
            tuple(chrom, f, tbi)
        }

    // Step 4: Join chunks with reference VCFs
    join_ref = split_chunks
        .combine(vcfs_ch, by: 0)

    // Step 5: Calculate scores
    CALC_SCORES(join_ref, score_file.collect())

    // Step 6: Merge all files
    merged_scores = MERGE_CHUNKS_SCORES(CALC_SCORES.out.scores.collect())
    merged_infos = MERGE_CHUNKS_INFOS(CALC_SCORES.out.infos.collect())

    // Step 7: Crate final report
    CREATE_HTML_REPORT(merged_scores, merged_infos)

}
