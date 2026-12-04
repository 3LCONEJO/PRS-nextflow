process filter_het {
    input:
    val signal
    val target
    path target_path

    output:
    val true, emit: listo
    path "${target_path}/${target}.valid.sample", emit: valid

    script:
    """
    Rscript -e "library(data.table);
    # Read in file
    data_dir <- '${target_path}'
    dat <- fread(file.path(data_dir, '${target}.QC.het'));
    # Get samples with F coefficient within 3 SD of the population mean
    valid <- dat[F<=mean(F)+3*sd(F) & F>=mean(F)-3*sd(F)]
    # print FID and IID for valid samples
    fwrite(valid[,c('FID','IID')], file.path(data_dir, '${target}.valid.sample'), sep='\t')
    "
    """
}
