process rm_dups {
    input:
    tuple path(data), val(gwas)

    output:
    tuple path("dedup-${gwas}.gz"), val(gwas)

    script:
    """
    gunzip -c ${data} |\
    awk '{seen[\$3]++; if(seen[\$3]==1){ print}}' |\
    gzip - > dedup-${gwas}.gz
    """
}
