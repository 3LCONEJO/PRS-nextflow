nextflow.enable.dsl = 2

include { unzip } from './unzip'
include { judge_sample_size } from './judge_sample_size'
include { plink_qc } from './plink_qc'
include { het_rate } from './het_rate'
include { rm_hicosnps } from './rm_hicosnps'
include { filter_het } from './filter_het'

workflow TARGET_prep {
    take:
    listo
    data
    target
    maf
    hwe
    geno
    mind

    main:
    unzip(data, target)
    fam = unzip.out.map { lista ->
        lista.find { archivo -> archivo.name.endsWith("${target}.fam") }
    }
    judge_sample_size(fam)
    judge_sample_size.out.view()

    target_path = fam.map { f -> f.parent }
    plink_qc(target_path, target, [maf, hwe, geno, mind])
    rm_hicosnps(plink_qc.out.listo, target_path, target)
    het_rate(rm_hicosnps.out.listo, target_path, target)
    filter_het(het_rate.out.listo, target, target_path)

    emit:
    target_path = target_path
    valid = filter_het.out.valid
}
