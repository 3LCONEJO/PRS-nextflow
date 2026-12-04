include { GWAS_prep } from './modules/GWAS_prep/main.nf'
include { TARGET_prep } from './modules/TARGET_prep/main.nf'
include { setup_env } from './modules/GENERAL/setup_env.nf'
include { check_sex } from './modules/GENERAL/check_sex.nf'
include { duplicate_snps_general } from './modules/GENERAL/duplicate_snps_general.nf'
include { missmatching_snps } from './modules/GENERAL/missmatching_snps.nf'
include { relatedness } from './modules/GENERAL/relatedness.nf'
include { final_qc } from './modules/GENERAL/final_qc.nf'

params {
    data: Path
    csv: Path
    outdir: Path
    target: String
    maf: Float
    hwe: Float
    geno: Float
    mind: Float
    rel_cutoff: Float
}

workflow {
    main:
    setup_env()
    GWAS_prep(setup_env.out.listo, params.data, params.csv)
    TARGET_prep(setup_env.out.listo, params.data, params.target, params.maf, params.hwe, params.geno, params.mind)
    missmatching_snps(TARGET_prep.out.target_path, params.target, GWAS_prep.out.ambiguous)
    duplicate_snps_general(TARGET_prep.out.target_path, params.target, missmatching_snps.out)
    check_sex(TARGET_prep.out.target_path, params.target, TARGET_prep.out.valid)
    relatedness(TARGET_prep.out.target_path, params.target, check_sex.out.valid, params.rel_cutoff)
    final_qc(TARGET_prep.out.target_path, params.target, relatedness.out.rel_id, duplicate_snps_general.out)

    publish:
    qc = final_qc.out.all
}

output {
    qc {path "../${params.outdir}/qc/"}
}
