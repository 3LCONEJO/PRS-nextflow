set -euo pipefail # Exit on error, undefined variables, or pipe failures

###########################################################################
# Proposito de este script: Preparar un ambiente de ejecución para el PRS #
# #########################################################################


# Primero, Definir la lista de paquetes a instalar, estos se instalaran usando
# mamba o conda, preferentemente mamba si está disponible ya que es más rápido

# Se separa con " " (espacio) No estoy seguro porque, olvide poner comas y funcionaba xd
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
