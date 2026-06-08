#!/usr/bin/bash
if [ $# -gt 3 -o $# -lt 2 ]; then #Comprobamos si nos han pasado dos argumentos
	echo "Número de parámetros incorrecto"
	echo "Modo de uso: $0 path_directorio_guarda_copias path_directorio_objetivo"
	exit 0
else #Comprobamos que los argumentos que nos han pasado corresponden a directorios
	Directorio="$1"
	Objetivo="$2"
	if [ -d $Directorio -a -d $Objetivo ]; then
		pwd > .temp
		if [ ${Directorio:0:1} = '.' ]; then #la ruta de directorio es parcial
			Directorio="$(cat .temp)${Directorio#.}"
		fi

		if [ ${Objetivo:0:1} = '.' ]; then #la ruta de objetivo es parcial
			Objetivo="$(cat .temp)${Objetivo#.}"
		fi

		echo -e "$Directorio\n$Objetivo" > ~/.conf_copia_seg.txt
		rm .temp

	else
		echo "Las rutas dadas no corresponden a directorios"
		echo "Modo de uso: $0 path_directorio_guarda_copias path_directorio_objetivo"
		exit 0
	fi
fi