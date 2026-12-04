
process standard_qc {
    input:
    path data
    val gwas

    output:
    tuple path ("filtered_${gwas}"), val(gwas)

    script:
    //Should Be a .gz file
    """
    gunzip -c ${data}/${gwas} |\
    awk 'NR==1 || (\$11 > 0.01) && (\$10 > 0.8) {print}' |\
    gzip  > filtered_${gwas}
    """
}
