
process integrity_check {
    input:
    path data_dir
    tuple val(gwas_file), val(expected_md5)

    output:
    stdout

    script:
    """
    archivo="${data_dir}/${gwas_file}"
    hash_md5=\$(md5sum "\$archivo" | awk '{print \$1}')
    if [ "\$hash_md5" = "${expected_md5}" ]; then
        echo "${gwas_file}: true"
    else
        echo "${gwas_file}: false"
    fi
    """
}

workflow VALIDATE {
    take:
    data_dir   // ruta o path del directorio con archivos GWAS
    csv_file   // ruta o canal con el CSV (col 1: archivo, col 2: md5)

    main:
    check_inputs = channel
        .fromPath(csv_file, checkIfExists: true)
        .splitCsv()
        .map { row ->
            tuple(row[0].toString().trim(), row[1].toString().trim())
        }

    results = integrity_check(
        data_dir,
        check_inputs
    )

    valid_files = results
        .map { line -> line.trim() }
        .filter { line -> line.endsWith(': true') }
        .map { line -> line.split(':')[0].trim() }

    emit:
    GWAS = valid_files
}
