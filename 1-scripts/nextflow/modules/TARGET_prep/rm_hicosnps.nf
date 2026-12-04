process rm_hicosnps {
    input:
    val signal
    path target_path
    val target

    output:
    val true, emit: listo
    path "${target_path}/${target}.QC.prune.{in,out}"

    script:
    """
    plink \
        --bfile "$target_path/${target}" \
        --keep "$target_path/${target}.QC.fam" \
        --extract "$target_path/${target}.QC.snplist" \
        --indep-pairwise 200 50 0.25 \
        --out "$target_path/${target}.QC"
    """
}
