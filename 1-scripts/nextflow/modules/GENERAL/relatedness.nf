
process relatedness {
    input:
    path target_path
    val target
    path valid
    val rel_cutoff

    output:
    path "${target_path}/${target}.QC.rel.id", emit: rel_id

    script:
    """
    echo "Relatedness PHENOTYPE BLIND"
    plink \
        --bfile ${target_path}/${target} \
        --extract ${target_path}/${target}.QC.prune.in \
        --keep ${valid} \
        --rel-cutoff ${rel_cutoff} \
        --out ${target_path}/${target}.QC \
        --seed 1311
    """
}
