process plink_qc {
    input:
    path target_path
    val target
    tuple val(maf), val(hwe), val(geno), val(mind)

    output:
    val true, emit: listo
    path "${target_path}/${target}.QC.{fam,hh,irem,log,snplist}"

    script:
    """
    plink --bfile "${target_path}/${target}" \
        --out "${target_path}/${target}.QC" \
        --maf $maf \
        --hwe $hwe \
        --geno $geno \
        --mind $mind \
        --write-snplist \
        --make-just-fam
    """
}
