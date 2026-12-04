process final_qc {
    input:
    path target_path
    val target
    path rel_id
    tuple path(a1_file), path(missmatch)

    output:
    path "${target_path}/${batch}_${target}.QC.*", emit: all
    path "${target_path}/${batch}_${target}.QC.bed", emit: qc_bed

    script:
    ultimo = a1_file.name
    batch = ultimo.tokenize('.')[0]
    """
    plink \\
        --bfile ${target_path}/${target} \
        --make-bed \
        --keep ${rel_id} \
        --out ${target_path}/${batch}_${target}.QC \
        --extract ${target_path}/${target}.QC.snplist \
        --exclude ${missmatch} \
        --a1-allele ${a1_file}
    """
}
