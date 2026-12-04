process missmatching_snps {
    input:
    path target_path
    val target
    tuple path(qc_gwas), val(gwas_name)

    output:
    tuple path("${target_path}/${target}_${gwas_name}.a1"), path("${target_path}/${target}_${gwas_name}.mismatch")


    script:
    """
    Rscript - <<'EOF' "${target_path}"
    args <- commandArgs(trailingOnly = TRUE)
    data_dir <- args[1]
    library(data.table)
    library(magrittr)
    library(R.utils)

    # 1 ===================================
    print("1. Mismatching SNPs")

    bim <- fread(file.path(data_dir, "${target}.bim")) %>%
        setnames(., colnames(.), c("CHR", "SNP", "CM", "BP", "B.A1", "B.A2")) %>%
        .[, c("B.A1", "B.A2") := list(toupper(B.A1), toupper(B.A2))]

    gwas <- fread("${qc_gwas}") %>%
        .[, c("A1", "A2") := list(toupper(A1), toupper(A2))]

    qc <- fread(file.path(data_dir, "${target}.QC.snplist"), header = FALSE)

    # 2 ===================================
    print("2. Merge summary statistic with target")
    str(bim)
    str(gwas)
    info <- merge(bim, gwas, by = c("SNP", "CHR", "BP")) %>%
        .[SNP %in% qc[, V1]]

    complement <- function(x) {
        switch(x,
            "A" = "T",
            "C" = "G",
            "T" = "A",
            "G" = "C",
            NA_character_
        )
    }

    info.match <- info[A1 == B.A1 & A2 == B.A2, SNP]

    com.snps <- info[
        sapply(B.A1, function(a) complement(a)) == A1 &
        sapply(B.A2, function(a) complement(a)) == A2,
        SNP
    ]

    bim[SNP %in% com.snps, c("B.A1", "B.A2") := list(
        sapply(B.A1, function(a) complement(a)),
        sapply(B.A2, function(a) complement(a))
    )]

    # 3 ===================================
    print("3. Identify SNPs that need recoding")
    recode.snps <- info[B.A1 == A2 & B.A2 == A1, SNP]
    bim[SNP %in% recode.snps, c("B.A1", "B.A2") := list(B.A2, B.A1)]

    com.recode <- info[
        sapply(B.A1, function(a) complement(a)) == A2 &
        sapply(B.A2, function(a) complement(a)) == A1,
        SNP
    ]

    bim[SNP %in% com.recode, c("B.A1", "B.A2") := list(
        sapply(B.A2, function(a) complement(a)),
        sapply(B.A1, function(a) complement(a))
    )]

    fwrite(bim[, c("SNP", "B.A1")], file.path(data_dir, "${target}_${gwas_name}.a1"), col.names = FALSE, sep = "\t")

    # 4 ===================================
    print("4. Write out mismatch SNPs")
    mismatch <- bim[
        !(SNP %in% info.match |
          SNP %in% com.snps |
          SNP %in% recode.snps |
          SNP %in% com.recode),
        SNP
    ]

    write.table(mismatch, file.path(data_dir,"${target}_${gwas_name}.mismatch"), col.names = FALSE, row.names = FALSE, quote = FALSE, sep = "\t")
    EOF
    """
}
