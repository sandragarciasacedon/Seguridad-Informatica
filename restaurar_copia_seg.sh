#!/usr/bin/bash
#función auxiliar para elegir de qué función hacer copia
escoger(){
	ls -lR "$dir_guardar" | grep -v ^total | grep -v ^"$dir_guardar" | tail -n +4 | grep '\S'> "$temp"
	i=0
	while read f1 f2 f3 f4 f5 mes dia hora nombre
	do
		copias[$i]=$nombre
		i=$((i+1))
		n=${hora:3:2}
		n=${n#0} #eliminamos el cero del principio si estamos en un minuto que empiece por cero para evitar que lo confunda con octal
		n=$((n+1))
		dia_falso=${dias_semana[$((n%4))]}
		semana_falsa=$((n/4 + 1)) #agrupaciones de 4 días para calcular la semana por la que vamos en total
		semana_falsa=$((semana_falsa%3 +1)) #como cada mes tiene tres semanas calculamos a qué semana del mes estamos
		mes_falso=$((n /12 + 1)) #agrupaciones de 12 días para calcular el mes por el que vamos 
	
		printf "\t%2d ). Mes:%s Semana:%s %s (Fecha real: %s %2s %s)\n" "$i" "$mes_falso" "$semana_falsa" "$dia_falso" "$mes" "$dia" "$hora" 
	done < "$temp"

	echo "Escribe el numero de la copia para restaurarla: "
	read copia
}



#Comprobación de parámetros, si nos pasan parámetros ejecutamos el programa igual pero damos un aviso de que no es necesario poner  nada
if [ $# -ne 0 ]; then 
    echo "Aviso: el fichero no necesita de parámetros para su ejecución"
    echo "Modo de uso: $0"
fi

#Obtenemos los directorios del archivo de configuración
dir_guardar=$(head -1 ~/.conf_copia_seg.txt)
dir_copiar=$(tail -1 ~/.conf_copia_seg.txt)
dir_padre=$(dirname "$dir_copiar")

echo "Copias disponibles: "
temp=$(mktemp)
copias[0]=''
dias_semana=(Domingo Lunes Martes Miercoles)

escoger
 
#Comprobamos que nos han pasado un dígito de los disponibles
cantidad=$(wc -l < "$temp")
while ! [[ "$copia" =~ ^[0-9]+$ ]] || [[ "$copia" -lt 1 ]] || [[ "$copia" -gt "$cantidad" ]]
do
	echo La opcion seleccionada no esta entre las posibles
	escoger 
done

#Quitamos al nombre el prefijo backup y la fecha para saber que tipo de copia es
nombre_copia=${copias[$copia -1]}
tipo=${nombre_copia%%_*}
tipo=${tipo#backup}

if [ "$tipo" = "completo" ]; then
	tar -xzf "$dir_guardar"mensual/"$nombre_copia" -C "$dir_padre"

else #Tenemos que buscar cual fue la última copia completa realizada antes de la copia que queremos implementar	
	#Ordenamos todas las copias por fecha
	temp2=$(mktemp)
	ls -lR "$dir_guardar" | sort -t '_' -k 2 -r | head -n -14 > "$temp2" #todas las copias ordenadas de la más antigua a la más reciente

	#Recorremos todas las copias hasta encontrar la completa
	encontrado=0
	while read f1 f2 f3 f4 f5 mes dia hora nombre
	do
		if [ $encontrado -eq 1 ]; then #Buscamos la copia completa anterior a la que queremos hacer
			if [[ "$nombre" == *"completo"* ]]; then
				copia_completa=$nombre
				break
			fi
		elif [ "$nombre" = "$nombre_copia" ]; then #Hemos encontrado el fichero de la copia que queremos
			encontrado=1		
		fi
	done < "$temp2"

	#Ahora que tenemos la copia completa podemos restaurarla
	tar -xzf "$dir_guardar"mensual/"$copia_completa" -C "$dir_padre"

	#Actuamos dependiendo del tipo de copia que queremos restaurarla
	if [ "$tipo" = "diferencial" ]; then
		#En las copias diferenciales una vez hemos restaurado la completa basta con restaurar la diferencial
		tar -xzf "$dir_guardar"semanal/"$nombre_copia" -C "$dir_padre"
	else # es incremental
		#Buscamos la diferencial anterior a la incremental
		encontrado=0
		while read f1 f2 f3 f4 f5 mes dia hora nombre
		do
			if [ $encontrado -eq 1 ]; then 
				if [[ "$nombre" == *"diferencial"* ]]; then
					copia_diferencial=$nombre
					encontrado=2
					break
				elif [[ "$nombre" == *"completo"* ]]; then
					#la copia diferencial se hizo justo después de una completa por lo que no hay que restaurar ninguna diferencial
					break
				fi
			elif [ "$nombre" = "$nombre_copia" ]; then #Hemos encontrado el fichero de la copia que queremos
				encontrado=1		
			fi
		done < "$temp2"

		if [ $encontrado -eq 2 ]; then 
			tar -xzf "$dir_guardar"semanal/"$copia_diferencial" -C "$dir_padre"
		fi

		#Restauramos las copias incrementales necesarias
		for i in {0..3};
		do
			restaurar=${copias[$i]}
			tar -xzf "$dir_guardar"diaria/"$restaurar" -C "$dir_padre"
			if [ "$restaurar" = "$nombre_copia" ]; then
				break
			fi
		done
	fi
fi


#Volvemos al directorio en el que estábamos inicialmente y borramos los ficheros temporales
rm -f "$temp"
rm -f "$temp2"
