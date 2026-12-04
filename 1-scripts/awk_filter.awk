# NR == 1 is the header line
# $10 is the INFO column
# $11 is the MAF column
NR==1 || ($10 > 0.01) && ($11 > 0.8) {print} # Print every line that satisfies the filter
