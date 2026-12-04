process check_sex {

    input:
    path target_path
    val target
    path valid

    output:
    path "${target_path}/${target}.QC.valid", emit: valid
    path "${target_path}/${target}.QC.sexcheck", emit: sexcheck

    script:
    """
    echo "Sex Check [1/2]"

    plink \
        --bfile ${target_path}/${target} \
        --extract ${target_path}/${target}.QC.prune.in \
        --keep ${valid} \
        --check-sex \
        --out ${target_path}/${target}.QC

    echo "Sex Check [2/2]"

    Rscript - << 'EOF' "${target_path}"
    library(data.table)
    args <- commandArgs(trailingOnly = TRUE)
    out_dir <- args[1]
    # Read in file
    valid <- fread(file.path(out_dir,"${target}.valid.sample"))
    dat <- fread(file.path(out_dir,"${target}.QC.sexcheck"))[FID%in%valid\$FID]
    fwrite(dat[STATUS=="OK",c("FID","IID")], file.path(out_dir,"${target}.QC.valid"), sep="\t")
    EOF
    """
}
