process setup_env{

    conda '../../2-data/env/PRS_env.yml'

    output:
    val true, emit: listo

    // Install lassosum package
    script:
    """
    MAKEVARS_TMP=\$(mktemp)
    echo "CXX11STD = -std=gnu++14" > "\$MAKEVARS_TMP"
    R_MAKEVARS_USER=\$MAKEVARS_TMP Rscript -e 'pak::pak("tshmak/lassosum")'
    rm "\$MAKEVARS_TMP"
    """
}
