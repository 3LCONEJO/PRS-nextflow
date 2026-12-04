process duplicate_snps_general {
    input:
    path target_path
    val target
    tuple path(a1_file), path(mismatch_file)

    output:
    tuple path(a1_file), path("updated_${mismatch_file.name}")

    script:
    """
    cp "${mismatch_file}" "updated_${mismatch_file.name}"
    awk 'seen[\$1]++ > 0' "${target_path}/${target}.QC.snplist" >> "updated_${mismatch_file.name}"
    """
}
