DATA_DIR="./2-data"
OUT_DIR="./3-output"

# Data Preparation
gunzip -c $DATA_DIR/Height.gwas.txt.gz > $OUT_DIR/2-data/Height.gwas.txt
head -n 10 $OUT_DIR/2-data/Height.gwas.txt

# File transfer
md5sum $DATA_DIR/Height.gwas.txt.gz

# Standard GWAS QC
gunzip -c $DATA_DIR/Height.gwas.txt.gz |\
awk 'NR==1 || ($11 > 0.01) && ($10 > 0.8) {print}' |\
gzip  > $OUT_DIR/Height.gz

# Duplicate SNPs
gunzip -c $OUT_DIR/Height.gz |\
awk '{seen[$3]++; if(seen[$3]==1){ print}}' |\
gzip - > $OUT_DIR/Height.nodup.gz

# Ambiguous SNPs
gunzip -c $OUT_DIR/Height.nodup.gz |\
awk '!( ($4=="A" && $5=="T") || \
        ($4=="T" && $5=="A") || \
        ($4=="G" && $5=="C") || \
        ($4=="C" && $5=="G")) {print}' |\
gzip > $OUT_DIR/Height.QC.gz
