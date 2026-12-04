process het_rate {
    input:
    val signal
    path target_path
    val target

    output:
    val true, emit: listo
    path "${target_path}/${target}.QC.het"

    script:
    """
    # Heterozygosity Rates
    plink \
        --bfile "${target_path}/${target}" \
        --extract "${target_path}/${target}.QC.prune.in" \
        --keep "${target_path}/${target}.QC.fam" \
        --het \
        --out "${target_path}/${target}.QC"
    """
}
