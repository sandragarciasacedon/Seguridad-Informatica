#!/usr/bin/bash
#Comprobación de parámetros, si nos pasan parámetros ejecutamos el programa igual pero damos un aviso de que no es necesario poner  nada
if [ $# -ne 0 ]; then 
    echo "Aviso: el fichero no necesita de parámetros para su ejecución"
    echo "Modo de uso: $0"
fi

#Obtenemos los directorios del archivo de configuración
dir_guardar=$(head -1 ~/.conf_copia_seg.txt)
dir_copiar=$(tail -1 ~/.conf_copia_seg.txt)

#separar ruta
dir_padre=$(dirname "$dir_copiar")
dir_nombre=$(basename "$dir_copiar")

minuto_actual=$(date +%M)
n=$((minuto_actual + 1))

mkdir -p "$dir_guardar/mensual"
mkdir -p "$dir_guardar/semanal"
mkdir -p "$dir_guardar/diaria"

touch $dir_guardar/.diferencial.txt

#ponemos un punto al nombre del fichero para que el usuario no lo vea y evitar que lo borre por error
snap_incremental="$dir_guardar/.incremental.snar" 
fecha="$dir_guardar/.diferencial.txt"


if [ $((n % 12)) -eq 0 ]; then #copia mensual
    
    num_copias_meses=$(ls -1 "$dir_guardar/mensual" | wc -l)
    
    if [ $num_copias_meses -eq 12 ]; then 
        antigua=$(ls -1t "$dir_guardar/mensual" | tail -1)
        rm -f  "$dir_guardar/mensual/$antigua"
    fi

    date > "$fecha"
  
    rm -f $snap_incremental

    cd "$dir_padre" && tar -czf "$dir_guardar/mensual/backupcompleto_$(date +%F_%H-%M).tar.gz" -g "$snap_incremental" "$dir_nombre"

elif [ $((n % 4)) -eq 0 ]; then #copia diferencial
    
    num_copias_semanas=$(ls -1 "$dir_guardar/semanal" | wc -l)

    if [ $num_copias_semanas -eq 3 ]; then 
        antigua=$(ls -1t "$dir_guardar/semanal" | tail -1)
        rm -f  "$dir_guardar/semanal/$antigua"
    fi

    cd "$dir_padre" && tar -czf "$dir_guardar/semanal/backupdiferencial_$(date +%F_%H-%M).tar.gz" -N "$(cat $fecha)" "$dir_nombre"

else #copia incremental    
    num_copias_dias=$(ls -1 "$dir_guardar/diaria" | wc -l)

    if [ $num_copias_dias -eq 4 ]; then
        antigua=$(ls -1t "$dir_guardar/diaria" | tail -1)
        rm -f  "$dir_guardar/diaria/$antigua"
    fi

    cd "$dir_padre" && tar -czf "$dir_guardar/diaria/backupincremental_$(date +%F_%H-%M).tar.gz" -g "$snap_incremental" "$dir_nombre"
fi