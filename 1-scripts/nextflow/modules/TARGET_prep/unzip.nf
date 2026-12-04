process unzip {
    input:
        path data
        val target
    output:
        path "${target}/*"
    script:
        """
        mkdir -p ${target}
        unzip -q "${data}/${target}.zip" -d ${target}
        """
}
