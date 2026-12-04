nextflow.enable.dsl = 2

include { VALIDATE } from './validate.nf'
include { standard_qc } from './standard_qc.nf'
include { rm_dups } from './rm_dups.nf'
include { rm_ambiguous } from './rm_ambiguous.nf'

workflow GWAS_prep {
    // Created a fake GWAS file for testing
    // It is the same that Height.gwas.txt.gz but with a different checksum
    // Changed the first snp to rs11311311

    take:
    listo
    data
    csv

    main:
    validated = VALIDATE(file(data), csv)
    validated.GWAS.view()

    standard_qc(params.data, validated.GWAS)
    rm_dups(standard_qc.out)
    rm_ambiguous(rm_dups.out)


    emit:
    qc = standard_qc.out
    dedup = rm_dups.out
    ambiguous = rm_ambiguous.out
}
