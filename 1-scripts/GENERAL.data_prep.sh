###########################################################################
# Proposito de este script: Procesar y preparar datos para obtener el PRS #
#                           Utilizando plink y R como software y          #
#                           como entorno de ejecución mamba o conda       #
#                           Input: Archivos de individuos diana           #
# #########################################################################


# Primero, Definir la lista de paquetes a instalar, estos se instalaran usando
# mamba o conda, preferentemente mamba si está disponible ya que es más rápido

# Se separa con " " (espacio) No estoy seguro porque, olvide poner comas y funcionaba xd
pk_list=("r-data.table" "plink" "r-magrittr" "r-r.utils" "r-devtools" "r-rcpparmadillo" "r-matrix" "r-pak")

if command -v mamba >/dev/null 2>&1; then
  PKG_MGR="mamba"
elif command -v conda >/dev/null 2>&1; then
  PKG_MGR="conda"
else
  echo "Ni mamba ni conda están disponibles en el PATH." >&2
  exit 1
fi

echo "Usando: $PKG_MGR"

# Se necesita shell hook para poder usarlos
# dentro de un entorno de ejecución no interactivo

if [[ "$PKG_MGR" == "mamba" ]]; then
    eval "$(mamba shell hook --shell bash)"
else
    eval "$(conda shell.bash hook)"
fi

# Se verifica que el entorno PRS ya exista y si no, se crea.

ENVS_PATH=$($PKG_MGR info --envs| awk '$NF ~ /^\// {print $NF}')
ENV_NAME=$(printf "%s\n" "$ENVS_PATH" | awk 'BEGIN {FS="/"} {print $NF}')

echo "Environments"
echo "------------"
echo "$ENV_NAME"
echo "------------"

bool=$(echo "$ENV_NAME" | awk 'BEGIN {exist="false"} {if ($NF == "PRS"){exist="true"}} END {print exist}')

if [[ "$bool" == "true" ]]; then
    echo "Environment PRS already exists"
else
    echo "Environment PRS does not exist"
    echo "Creating environment PRS"
    echo "Executing: $PKG_MGR create -n PRS "
    $PKG_MGR create -n PRS
    echo "Environment PRS created"
fi

# Se activa el entorno PRS y se configuran las variables de entorno
# NOTA: Creo que no funciona utilizar el env config, esto es para
#       instalar un paquete de R que necesita una version específica del
#       compilador C++. Más adelante se configuran las variables de entorno
#       para que el paquete se compile correctamente.

echo "Activating environment PRS"
$PKG_MGR activate PRS
#$PKG_MGR env config vars set -n PRS PKG_CXXFLAGS="-std=gnu++14"
#$PKG_MGR deactivate && $PKG_MGR activate PRS

ACT_ENV=$($PKG_MGR info --envs | awk '/\*/ {print $NF}') # Simplemente verifica el entorno activo (marcado por *)
echo "Activated environment: $ACT_ENV"

# Cree una funcion sencilla que verifica si un paquete está instalado
# y si no lo está, lo instala.
# Para verificarlo, imprime la lista de paquetes instalados
# y busca el paquete.

check() {
    local installable="$1"
    echo "Checking for $installable"
    check=$($PKG_MGR list | awk 'BEGIN {found=0} tolower($0) ~ /'$installable'/ {found=1} END {if (found) print "'$installable' Found"}')
    echo "Check result: $check"
    if [[ "$check" == "$installable Found" ]]; then
        echo "$installable is installed"
    else
        echo "$installable is not installed"
        echo "Installing $installable"
        $PKG_MGR install -n PRS -c conda-forge -c bioconda -y $installable
    fi
}

for pkg in "${pk_list[@]}"; do
    check "$pkg"
done


# Esta parte instala el paquete lassosum en R.
MAKEVARS_TMP=$(mktemp)
echo "CXX11STD = -std=gnu++14" > "$MAKEVARS_TMP"
R_MAKEVARS_USER="$MAKEVARS_TMP" Rscript -e 'pak::pak("tshmak/lassosum")'
rm "$MAKEVARS_TMP"

# Esto es completamente inutil y estoy pensando seriamente en poner un arg
# para quitarlo, aunque quizas sea util si se usa para verificar algo antes de
# correr el script, pero no es necesario.

echo "Cool. Now we can start!"
sleep 0.01
echo "Empezando entrada epica..."

sleep 0.1
echo "     ___         ___           ___     "
sleep 0.1
echo "    /  /\       /  /\         /  /\    "
sleep 0.1
echo "   /  /::\     /  /::\       /  /:/_   "
sleep 0.1
echo "  /  /:/\:\   /  /:/\:\     /  /:/ /\  "
sleep 0.1
echo " /  /:/~/:/  /  /:/~/:/    /  /:/ /::\ "
sleep 0.1
echo "/__/:/ /:/  /__/:/ /:/___ /__/:/ /:/\:\ "
sleep 0.1
echo "\\  \:\/:/   \  \:\/:::::/ \  \:\/:/~/:/"
sleep 0.1
echo " \\  \::/     \  \::/~~~~   \  \::/ /:/ "
sleep 0.1
echo "  \\  \:\      \  \:\        \__\/ /:/  "
sleep 0.1
echo "   \\  \:\      \  \:\         /__/:/   "
sleep 0.1
echo "    \__\/       \__\/         \__\/    "
sleep 0.5

# Aqui se inician las variables que contienen las rutas de los directorios
# para los datos, los resultados y los scripts.
# Estoy pensando en utilizar un archivo externo para definir estas rutas.
# Y añadir otras variables necesarias para el análisis.

DATA_DIR="./2-data"
OUT_DIR="./3-output"
SCRIPT_DIR="./1-scripts"

# Se comprueba si el directorio de salida existe, y si no, se crea.

echo "Checking output directory..."
if [ ! -d $OUT_DIR ]; then
    echo "Output directory does not exist. Creating..."
    mkdir -p $OUT_DIR
    if [ ! -d "$OUT_DIR/EUR" ]; then
        echo "Creating EUR subdirectory..."
        mkdir -p "$OUT_DIR/EUR"
    fi
fi

if ! compgen -G "$OUT_DIR/EUR/EUR.*" >/dev/null 2>&1; then
  unzip -q "$DATA_DIR/EUR.zip" -d "$OUT_DIR/EUR"
fi
echo "EUR data unzipped."

# Sample size (Recomended: >100 individuals)
if [[ $(awk '{count++} END {print count}' "$OUT_DIR/EUR/EUR.fam") -gt 100 ]]; then
    echo "Sample size is OK."
else
    echo "Sample size is too small."
fi

# A partir de aqui se ejecutan los comandos de PLINK para realizar el QC.
# Los parametros utilizados son copia directa del siguiente tutorial:
# https://choishingwan.github.io/PRS-Tutorial/target/

# Standard GWAS QC
plink --bfile "$OUT_DIR/EUR/EUR" \
    --out "$OUT_DIR/EUR/EUR.QC" \
    --maf 0.01 \
    --hwe 1e-6 \
    --geno 0.01 \
    --mind 0.01 \
    --write-snplist \
    --make-just-fam

# Remove High Correlated SNPs
plink \
    --bfile "$OUT_DIR/EUR/EUR" \
    --keep "$OUT_DIR/EUR/EUR.QC.fam" \
    --extract "$OUT_DIR/EUR/EUR.QC.snplist" \
    --indep-pairwise 200 50 0.25 \
    --out "$OUT_DIR/EUR/EUR.QC"

# Heterozygosity Rates
plink \
    --bfile "$OUT_DIR/EUR/EUR" \
    --extract "$OUT_DIR/EUR/EUR.QC.prune.in" \
    --keep "$OUT_DIR/EUR/EUR.QC.fam" \
    --het \
    --out "$OUT_DIR/EUR/EUR.QC"

# Validate Samples
# Aqui creo que es importante comentar lo que entiendo, ya que no es mi codigo.
# Este codigo simplemente valida los samples
# basado en los coeficientes de heterozigosis.
# Se queda con los que tienen valores F que
# estan dentro de 3 desviaciones estandar de la media.

Rscript -e "library(data.table);
# Read in file
data_dir <- '$OUT_DIR'
dat <- fread(file.path(data_dir, 'EUR', 'EUR.QC.het'));
# Get samples with F coefficient within 3 SD of the population mean
valid <- dat[F<=mean(F)+3*sd(F) & F>=mean(F)-3*sd(F)]
# print FID and IID for valid samples
fwrite(valid[,c('FID','IID')], file.path(data_dir, 'EUR', 'EUR.valid.sample'), sep='\t')
"

# Mismatching SNPs
# Se comparan los alelos de cada SNP del archivo BIM con los del GWAS.
# Si coinciden directamente, no requieren cambios.
#
# Si complement(B.A1) == A1 y complement(B.A2) == A2,
# los alelos coinciden al complementar (cambio de hebra).
#
# Si B.A1 == A2 y B.A2 == A1,
# los alelos están en orden inverso y se intercambian.
#
# Si complement(B.A1) == A2 y complement(B.A2) == A1,
# hay que complementar e intercambiar los alelos.
#
# Los SNP que no coinciden bajo ninguno de estos casos se clasifican
# como mismatch; el código posterior determina si se excluyen.

printf "Mismatching SNPs\n"
Rscript - <<'EOF' "$OUT_DIR"
args <- commandArgs(trailingOnly = TRUE)
data_dir <- args[1]
library(data.table)
library(magrittr)
library(R.utils)

# 1 ===================================
print("1. Mismatching SNPs")

bim <- fread(file.path(data_dir,"EUR", "EUR.bim")) %>%
    setnames(., colnames(.), c("CHR", "SNP", "CM", "BP", "B.A1", "B.A2")) %>%
    .[, c("B.A1", "B.A2") := list(toupper(B.A1), toupper(B.A2))]

height <- fread(file.path(data_dir, "Height.QC.gz")) %>%
    .[, c("A1", "A2") := list(toupper(A1), toupper(A2))]

qc <- fread(file.path(data_dir, "EUR", "EUR.QC.snplist"), header = FALSE)

# 2 ===================================
print("2. Merge summary statistic with target")
str(bim)
str(height)
info <- merge(bim, height, by = c("SNP", "CHR", "BP")) %>%
    .[SNP %in% qc[, V1]]

complement <- function(x) {
    switch(x,
        "A" = "T",
        "C" = "G",
        "T" = "A",
        "G" = "C",
        NA_character_
    )
}

info.match <- info[A1 == B.A1 & A2 == B.A2, SNP]

com.snps <- info[
    sapply(B.A1, function(a) complement(a)) == A1 &
    sapply(B.A2, function(a) complement(a)) == A2,
    SNP
]

bim[SNP %in% com.snps, c("B.A1", "B.A2") := list(
    sapply(B.A1, function(a) complement(a)),
    sapply(B.A2, function(a) complement(a))
)]

# 3 ===================================
print("3. Identify SNPs that need recoding")
recode.snps <- info[B.A1 == A2 & B.A2 == A1, SNP]
bim[SNP %in% recode.snps, c("B.A1", "B.A2") := list(B.A2, B.A1)]

com.recode <- info[
    sapply(B.A1, function(a) complement(a)) == A2 &
    sapply(B.A2, function(a) complement(a)) == A1,
    SNP
]

bim[SNP %in% com.recode, c("B.A1", "B.A2") := list(
    sapply(B.A2, function(a) complement(a)),
    sapply(B.A1, function(a) complement(a))
)]

fwrite(bim[, c("SNP", "B.A1")], file.path(data_dir, "EUR", "EUR.a1"), col.names = FALSE, sep = "\t")

# 4 ===================================
print("4. Write out mismatch SNPs")
mismatch <- bim[
    !(SNP %in% info.match |
      SNP %in% com.snps |
      SNP %in% recode.snps |
      SNP %in% com.recode),
    SNP
]

write.table(mismatch, file.path(data_dir,"EUR","EUR.mismatch"), col.names = FALSE, row.names = FALSE, quote = FALSE, sep = "\t")
EOF

# Duplicated SNPs
# Se identifican y se guardan los SNPs duplicados.
# Los guardo dentro del mismo archivo que los SNPs no coincidentes.
# No es correcto por nombre pero es mas conveniente asi.

echo $OUT_DIR/EUR.QC.snplist |\
awk '{seen[$1]++; if(seen[$1]>1){ print}}' >> $OUT_DIR/EUR/EUR.mismatch

# Sex Check
# Compara el sexo de los metadatos con el genotipo
# Utilizando plink, se verifica el sexo de los individuos.
# Despues se filtran los individuos validados anteriormente si no coinciden.

echo "Sex Check [1/2]"

plink \
    --bfile $OUT_DIR/EUR/EUR \
    --extract $OUT_DIR/EUR/EUR.QC.prune.in \
    --keep $OUT_DIR/EUR/EUR.valid.sample \
    --check-sex \
    --out $OUT_DIR/EUR/EUR.QC

echo "Sex Check [2/2]"

Rscript - << 'EOF' "$OUT_DIR"
library(data.table)
args <- commandArgs(trailingOnly = TRUE)
out_dir <- args[1]
# Read in file
valid <- fread(file.path(out_dir,"EUR","EUR.valid.sample"))
dat <- fread(file.path(out_dir,"EUR","EUR.QC.sexcheck"))[FID%in%valid$FID]
fwrite(dat[STATUS=="OK",c("FID","IID")], file.path(out_dir,"EUR","EUR.QC.valid"), sep="\t")
EOF

# Relatedness PHENOTYPE BLIND
# Se calcula la relacion entre los individuos basado en sus genotipos.
# Se utiliza un algoritmo llamado greedy algorithm.
# No estoy seguro de que hace. Tengo que investigar.
# Ademas no es phenotype aware, por lo que puede ser sesgado y perder informacion
# de casos de interes.

echo "Relatedness PHENOTYPE BLIND"
plink \
    --bfile $OUT_DIR/EUR/EUR \
    --extract $OUT_DIR/EUR/EUR.QC.prune.in \
    --keep $OUT_DIR/EUR/EUR.QC.valid \
    --rel-cutoff 0.125 \
    --out $OUT_DIR/EUR/EUR.QC \
    --seed 1311

# FINAL QC
# Se realiza una calidad de datos final,
# incluyendo la exclusion de SNPs que no pasan los filtros.
echo "FINAL QC"
plink \
    --bfile $OUT_DIR/EUR/EUR \
    --make-bed \
    --keep $OUT_DIR/EUR/EUR.QC.rel.id \
    --out $OUT_DIR/EUR/EUR.QC \
    --extract $OUT_DIR/EUR/EUR.QC.snplist \
    --exclude $OUT_DIR/EUR/EUR.mismatch \
    --a1-allele $OUT_DIR/EUR/EUR.a1

echo "EUR data QC complete."

echo "LASSO started."
Rscript $SCRIPT_DIR/lasso.r "$OUT_DIR"
