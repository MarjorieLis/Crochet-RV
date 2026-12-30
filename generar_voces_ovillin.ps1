$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Speech
$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer

$voz = $synth.GetInstalledVoices() | Where-Object { $_.VoiceInfo.Culture.Name -eq "es-MX" -and $_.VoiceInfo.Gender -eq "Female" } | Select-Object -First 1
if ($voz) {
    $synth.SelectVoice($voz.VoiceInfo.Name)
    Write-Host "Usando voz:" $voz.VoiceInfo.Name
} else {
    Write-Host "Advertencia: no se encontro voz es-MX femenina, usando voz predeterminada."
}
$synth.Rate = 0
$synth.Volume = 100

$dir = Join-Path $PSScriptRoot "assets\voz"
if (-not (Test-Path $dir)) {
    New-Item -ItemType Directory -Path $dir | Out-Null
}

$guion = [ordered]@{
    "bienvenida"        = "¡Hola! Bienvenido a Crochet RV. Soy Ovillín, tu guía virtual. Aprenderás postura, nudo deslizado, cadeneta, punto bajo y tu primera hilera completa."
    "postura_ganchillo" = "Postura, fase 1, paso 1 de 4: toma el ganchillo. Pellizca la parte plana con pulgar e índice y levántalo."
    "postura_gancho_medio"  = "Paso 2 de 4: dedo medio. Apóyalo debajo del mango."
    "postura_gancho_retoma" = "Vuelve a tomarlo. Pellizca la parte plana y seguimos donde ibas."
    "postura_gancho_punta"  = "Paso 3 de 4: punta a la izquierda. Gira la muñeca hasta que la punta mire a tu mano izquierda."
    "postura_gancho_manten" = "Paso 4 de 4: mantén el agarre. No lo sueltes."
    "postura_prepara"   = "Prepara tu mano. Gira tu palma izquierda hacia ti y levanta el dedo índice."
    "postura_sosten"    = "Sujeta la lana con tres dedos. Dobla meñique, anular y medio. Deja índice y pulgar abiertos, en forma de ele."
    "corr_parte_plana"     = "Tómalo de la parte plana."
    "corr_junta_plana"     = "Junta pulgar e índice en la parte plana."
    "corr_levanta_gancho"  = "Levanta un poco el ganchillo."
    "corr_dedo_medio"      = "Apoya el dedo medio debajo del mango."
    "corr_punta_izquierda" = "Apunta el ganchillo hacia la izquierda."
    "corr_gira_palma"   = "Gira la palma hacia ti."
    "corr_levanta_indice" = "Levanta el índice."
    "corr_detras_indice"  = "Pasa la lana por detrás del índice, no por delante."
    "corr_baja_dedos"  = "Baja meñique, anular y medio."
    "corr_abre_pulgar" = "Abre el pulgar."
    "corr_desde_atras"        = "Pasa la lana desde atrás, entre meñique y anular."
    "postura_menique"   = "Postura, fase 2, paso 1 de 3: entre meñique y anular. Con tu mano derecha, toma la lana y pásala entre el meñique y el anular izquierdo."
    "postura_anular"    = "Postura, fase 2, paso 2 de 3: sobre anular y medio. Sin soltar la lana, crúzala por la palma sobre el anular y el dedo medio."
    "postura_tensar"    = "Postura, fase 2, paso 3 de 3: detrás del índice levantado. Lleva la lana por detrás de tu dedo índice izquierdo levantado."
    "postura_mantener"  = "¡Perfecto! Mantén la tensión sobre el índice levantado un segundo."
    "postura_anillo"    = "Acerca la lana al anillo guía-hilo en tu mano izquierda."
    "tejer_gancho"       = "Agarre para tejer, paso 1 de 4: toma el ganchillo con tu mano derecha. Tu tejido ya está puesto en él."
    "tejer_puno"         = "Paso 2: lleva tu mano izquierda a la hebra y atrápala con meñique y anular."
    "tejer_indice"       = "Paso 3: mete el índice por debajo de la hebra y levántalo, con la lana encima."
    "tejer_vuelve"       = "Vuelve a tu agarre. Toma el ganchillo y pellizca el tejido con pulgar y medio."
    "tejer_sujeta"       = "Sujeta el tejido con pulgar y medio, y estira el índice para tensar."
    "corr_t_acerca"      = "Acerca tu mano izquierda abierta a la hebra."
    "corr_t_cierra"      = "Cierra meñique y anular sobre la hebra."
    "corr_t_baja_indice" = "Baja el índice y mételo debajo de la hebra."
    "corr_t_levanta"     = "Ahora levanta el índice, con la hebra encima."
    "corr_t_estira"      = "Estira el índice para tensar la hebra."
    "corr_t_baja_punta"  = "Baja primero la punta, por debajo de la hebra."
    "corr_t_detras"      = "Pasa la punta por detrás de la hebra, no por delante."
    "corr_t_no_sueltes"  = "No sueltes el tejido mientras jalas."
    "toma_ganchillo"    = "Toma el ganchillo. Sujeta el mango verde con tu mano derecha para empezar."
    "nudo_indice"       = "Nudo deslizado, paso 1 de 8: con tu mano derecha, toma la punta de la lana y ponla sobre la yema de tu índice izquierdo."
    "nudo_vuelta"       = "Paso 2: da una vuelta. Pasa la lana alrededor de la yema de tu índice hasta que se cruce."
    "nudo_cruce"        = "Paso 3: sujeta el cruce. Junta tu pulgar y tu índice izquierdos sobre el cruce de la lana."
    "nudo_meter_lazo"   = "Paso 4: mete el ganchillo. Tómalo con tu mano derecha y pasa la punta por dentro del lazo."
    "nudo_sacar_hebra"  = "Paso 6: saca la hebra. Trae el ganchillo hacia ti, por dentro del lazo, sin soltar el cruce."
    "corr_n_yema"       = "Acerca la lana a la yema de tu índice."
    "corr_n_retoma"     = "Vuelve a tomar la punta de la lana."
    "corr_n_sigue"      = "Sigue dando la vuelta hasta cruzar la lana."
    "corr_n_junta"      = "Junta pulgar e índice sobre el cruce."
    "corr_n_dentro"     = "Pasa la punta por dentro del lazo."
    "corr_n_saca_dentro" = "Sácala por dentro del lazo."
    "corr_n_hacia_ti"   = "Trae el ganchillo hacia ti."
    "corr_n_no_sueltes" = "No sueltes el cruce."
    "nudo_toma_hebras"   = "Paso 7: toma las dos hebras. Suelta el lazo y pellizca las dos hebras juntas, debajo del nudo."
    "nudo_cierra"        = "Paso 8: ajusta el nudo. Sin soltarlas, jala las dos hebras hacia abajo hasta que el nudo se cierre."
    "corr_n_jala_gancho" = "Ahora jala el ganchillo hacia ti."
    "corr_n_abre"        = "Abre los dedos y suelta el lazo."
    "corr_n_pellizca"    = "Pellizca las dos hebras debajo del nudo."
    "corr_n_jala_hebras" = "Jala las dos hebras hacia abajo."
    "cadeneta_lazada"   = "Haz una lazada. Pasa el gancho por debajo de la hebra brillante y súbelo por detrás."
    "cadeneta_pasar"    = "Pasa la hebra por el lazo. Jala el ganchillo hacia atrás: la hebra brillante sale por dentro del lazo."
    "demo_n1"             = "Demostración del nudo. Da una vuelta de lana en la yema del índice."
    "demo_n2"             = "Baja el pulgar y sujeta el cruce."
    "demo_n3"             = "Mete el gancho por dentro del lazo."
    "demo_n4"             = "Pasa detrás de la hebra brillante y jálala por el lazo."
    "demo_n5"             = "Suelta el lazo, pellizca las dos hebras y jala."
    "demo_c1"             = "Demostración de la cadeneta. Cierra meñique y anular sobre la hebra."
    "demo_c2"             = "Mete el índice por debajo y levántalo, con la lana encima."
    "demo_c3"             = "Lleva pulgar y dedo medio al nudo, y pellízcalo."
    "demo_c4"             = "Lazada: pasa el gancho por debajo de la hebra y súbelo."
    "demo_c5"             = "Jala hacia atrás: la hebra sale por dentro del lazo."
    "demo_c6"             = "¡Ya hay una cadena! Repite: lazada y jalar."
    "demo_p1"             = "Demostración de la postura. Pellizca la parte plana del ganchillo y levántalo."
    "demo_p2"             = "Apoya el dedo medio debajo."
    "demo_p3"             = "Gira la muñeca: la punta mira a la izquierda."
    "demo_p4"             = "Así se sostiene, sin apretar."
    "demo_p5"             = "Mano izquierda: palma hacia ti, e índice arriba."
    "demo_p6"             = "Pasa la lana desde atrás, entre meñique y anular."
    "demo_p7"             = "Crúzala por delante de los dedos."
    "demo_p8"             = "Pásala por detrás del índice."
    "demo_p9"             = "Dobla tres dedos. Índice y pulgar quedan en ele."
    "demo_b1"             = "Demostración del punto bajo. Pellizca la cadena, con el índice estirado."
    "demo_b2"             = "Mete el gancho por el agujero de la cadena."
    "demo_b3"             = "Lazada: pasa el gancho por debajo de la hebra y súbelo."
    "demo_b4"             = "Jala por la cadena: quedan 2 lazos en el gancho."
    "demo_b5"             = "Haz otra lazada."
    "demo_b6"             = "Jala por los 2 lazos: ¡un punto bajo!"
    "corr_n_tras"         = "Pasa el gancho detrás de la hebra brillante."
    "nudo_pesca"          = "Paso 5: pesca la hebra. Pasa el gancho por detrás de la hebra brillante."
    "nudo_jala_pesca"     = "Ahora trae el ganchillo hacia ti. La hebra brillante viene con él."
    "corr_n_se_escapo"    = "Se escapó la hebra. Vuelve a pasar el gancho por detrás."
    "tejer_pellizca_nudo" = "Paso 4: pellizca el nudo. Lleva tu mano izquierda hasta el punto amarillo, y junta el pulgar y el dedo medio. El índice queda estirado."
    "corr_t_al_nudo"      = "Acerca tu mano izquierda al nudo, hasta el punto amarillo."
    "corr_t_dedo_medio"   = "Usa el dedo medio, no el índice."
    "corr_t_junta"        = "Junta el pulgar y el dedo medio sobre el nudo."
    "pb_entrar"         = "Punto bajo, paso 1 de 5: mete por la cadena. Introduce la punta del gancho de frente por el aro celeste."
    "pb_lazada1"        = "Punto bajo, paso 2 de 5: toma lazada detrás. Pasa la punta por debajo de la hebra y súbela por detrás."
    "pb_sacar1"         = "Punto bajo, paso 3 de 5: jala por la cadena. Saca el hilo hacia adelante; quedarán 2 orificios en el gancho."
    "pb_lazada2"        = "Punto bajo, paso 4 de 5: con 2 orificios en el gancho, toma lazada de nuevo rodeando la hebra tensa. Otra vez: por debajo de la hebra y arriba por detrás."
    "pb_cerrar"         = "Punto bajo, paso 5 de 5: pasa por los 2 orificios. Jala hacia atrás atravesando los 2 orificios que quedan."
    "recompensa"        = "¡Muy bien! Ganaste una recompensa. Cuando termines de leer, toca Continuar."
    "completado"        = "¡Completado! Mira tu pieza 3D en la mesa."
    "repite_pasos"      = "¡Muy bien! Repite los mismos pasos para el siguiente punto."
    "reto_intro"        = "¡Reto final! Elabora una hilera completa: 1 nudo deslizado, 8 cadenetas y 7 puntos bajos."
    "reto_cadeneta"     = "¡Excelente nudo! Ahora teje 8 cadenetas base."
    "reto_pb"           = "¡Muy bien! Ahora teje 7 puntos bajos para completar tu hilera."
    "reto_completado"   = "¡Felicidades! Completaste tu primera hilera de crochet. Mira tu pieza tejida sobre la mesa."
}

foreach ($clave in $guion.Keys) {
    $salida = Join-Path $dir "$clave.wav"
    $synth.SetOutputToWaveFile($salida)
    $synth.Speak($guion[$clave])
    $synth.SetOutputToNull()
    Write-Host "Generado: $clave.wav"
}

$synth.Dispose()
Write-Host "Listo: $($guion.Count) audios regenerados en $dir"
