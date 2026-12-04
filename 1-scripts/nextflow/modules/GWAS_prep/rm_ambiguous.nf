process rm_ambiguous {
    input:
    tuple path(data), val(gwas)

    output:
    tuple path("QC_${gwas}"), val(gwas)

    script:
    """
    gunzip -c ${data} |\
    awk '!( (\$4=="A" && \$5=="T") || \
            (\$4=="T" && \$5=="A") || \
            (\$4=="G" && \$5=="C") || \
            (\$4=="C" && \$5=="G")) {print}' |\
    gzip > QC_${gwas}
    """
}
