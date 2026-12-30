extends RefCounted

# Textos y contenidos de las lecciones. Se pueden corregir aquí sin tocar la lógica de la aplicación.
# Si cambia una frase que Ovillín dice en voz alta, hay que cambiarla también en generar_voces_ovillin.ps1.

const VERSION_APP: String = "2.20"

# Partes de cada demostración.
const DEMOS: Dictionary = {
	"postura": [
		"Pellizca la parte plana del ganchillo y levántalo",
		"Apoya el dedo medio debajo",
		"Gira la muñeca: la punta mira a la izquierda",
		"Así se sostiene, sin apretar",
		"Mano izquierda: palma hacia ti e índice arriba",
		"Pasa la lana desde atrás, entre meñique y anular",
		"Crúzala por delante de los dedos",
		"Pásala por detrás del índice",
		"Dobla tres dedos. Índice y pulgar quedan en L",
	],
	"nudo": [
		"Da una vuelta de lana en la yema del índice",
		"Baja el pulgar y sujeta el cruce",
		"Mete el gancho por dentro del lazo",
		"Pasa detrás de la hebra brillante y jálala por el lazo",
		"Suelta el lazo, pellizca las dos hebras y jala",
	],
	"cadeneta": [
		"Cierra meñique y anular sobre la hebra",
		"Mete el índice por debajo y levántalo con la lana encima",
		"Lleva pulgar y dedo medio al nudo y pellízcalo",
		"Lazada: pasa el gancho por debajo de la hebra y súbelo",
		"Jala hacia atrás: la hebra sale por dentro del lazo",
		"¡Ya hay una cadena! Repite: lazada y jalar",
	],
	"punto_bajo": [
		"Pellizca la cadena, con el índice estirado",
		"Mete el gancho por el agujero de la cadena",
		"Lazada: pasa el gancho por debajo de la hebra y súbelo",
		"Jala por la cadena: quedan 2 lazos en el gancho",
		"Haz otra lazada",
		"Jala por los 2 lazos: ¡un punto bajo!",
	],
}

# Dónde empieza y termina cada parte dentro de su demostración (de 0 a 1).
const CORTES_DEMO: Dictionary = {
	"postura": [0.0, 0.1112, 0.2223, 0.3334, 0.4445, 0.5556, 0.6667, 0.7778, 0.8889, 1.0],
	"nudo": [0.0, 0.30, 0.40, 0.51, 0.75, 1.0],
	"cadeneta": [0.0, 0.1667, 0.3334, 0.5001, 0.6667, 0.8334, 1.0],
	"punto_bajo": [0.0, 0.1667, 0.3334, 0.5001, 0.6667, 0.8334, 1.0],
}

const NOMBRES_DEMO: Dictionary = {"postura": "Postura", "nudo": "Nudo", "cadeneta": "Cadeneta", "punto_bajo": "Punto Bajo"}

# Nudo deslizado: título y ayuda de cada paso.
const NUDO_TITULOS: Array[String] = [
	"Lana sobre el índice",
	"Da una vuelta",
	"Sujeta el cruce",
	"Mete el ganchillo",
	"Pesca la hebra",
	"Saca la hebra",
	"Toma las dos hebras",
	"Ajusta el nudo",
]

const NUDO_AYUDAS: Array[String] = [
	"Con tu mano derecha, pon la lana sobre la yema de tu índice izquierdo",
	"Pasa la lana alrededor de la yema de tu índice hasta que se cruce",
	"Junta tu pulgar y tu índice izquierdos sobre el cruce de la lana",
	"Tómalo con tu mano derecha y pasa la punta por dentro del lazo",
	"Pasa el gancho por detrás de la hebra brillante",
	"Trae el ganchillo hacia ti, por dentro del lazo, sin soltar el cruce",
	"Suelta el lazo y pellizca las dos hebras juntas, debajo del nudo",
	"Sin soltarlas, jala las dos hebras hacia abajo hasta que el nudo se cierre",
]

# Agarre para tejer: título y ayuda de cada paso.
const TEJER_TITULOS: Array[String] = [
	"Toma el ganchillo",
	"Cierra meñique y anular",
	"Índice por debajo",
	"Pellizca el nudo",
]

const TEJER_AYUDAS: Array[String] = [
	"Tu tejido ya está puesto en él. Tómalo con tu mano derecha",
	"Lleva tu mano izquierda a la hebra y atrápala con esos dos dedos",
	"Mete el índice por debajo de la hebra y levántalo con la lana encima",
	"Lleva tu mano izquierda hasta el punto amarillo, junto al ganchillo",
]

# Audios de Ovillín en res://assets/voz/.
const CLAVES_VOZ: Array[String] = [
	"bienvenida",
	"postura_ganchillo",
	"postura_gancho_medio",
	"postura_gancho_punta",
	"postura_gancho_manten",
	"postura_gancho_retoma",
	"corr_parte_plana",
	"corr_junta_plana",
	"corr_levanta_gancho",
	"corr_dedo_medio",
	"corr_punta_izquierda",
	"postura_prepara",
	"postura_menique",
	"postura_anular",
	"postura_anillo",
	"postura_tensar",
	"postura_mantener",
	"postura_sosten",
	"corr_gira_palma",
	"corr_levanta_indice",
	"corr_detras_indice",
	"corr_baja_dedos",
	"corr_abre_pulgar",
	"corr_desde_atras",
	"toma_ganchillo",
	"tejer_gancho",
	"tejer_puno",
	"tejer_indice",
	"tejer_vuelve",
	"tejer_sujeta",
	"corr_t_acerca",
	"corr_t_cierra",
	"corr_t_baja_indice",
	"corr_t_levanta",
	"corr_t_estira",
	"corr_t_baja_punta",
	"corr_t_detras",
	"corr_t_no_sueltes",
	"nudo_indice",
	"nudo_vuelta",
	"nudo_cruce",
	"nudo_meter_lazo",
	"nudo_sacar_hebra",
	"nudo_cierra",
	"corr_n_yema",
	"corr_n_retoma",
	"corr_n_sigue",
	"corr_n_junta",
	"corr_n_dentro",
	"corr_n_saca_dentro",
	"corr_n_hacia_ti",
	"corr_n_jala_gancho",
	"corr_n_abre",
	"corr_n_pellizca",
	"corr_n_jala_hebras",
	"nudo_toma_hebras",
	"corr_n_no_sueltes",
	"cadeneta_lazada",
	"cadeneta_pasar",
	"pb_entrar",
	"pb_lazada1",
	"pb_sacar1",
	"pb_lazada2",
	"pb_cerrar",
	"recompensa",
	"completado",
	"repite_pasos",
	"reto_intro",
	"reto_cadeneta",
	"reto_pb",
	"reto_completado",
	"demo_n1",
	"demo_n2",
	"demo_n3",
	"demo_n4",
	"demo_n5",
	"demo_c1",
	"demo_c2",
	"demo_c3",
	"demo_c4",
	"demo_c5",
	"demo_c6",
	"corr_n_tras",
	"nudo_pesca",
	"nudo_jala_pesca",
	"corr_n_se_escapo",
	"tejer_pellizca_nudo",
	"corr_t_al_nudo",
	"corr_t_dedo_medio",
	"corr_t_junta",
	"demo_p1",
	"demo_p2",
	"demo_p3",
	"demo_p4",
	"demo_p5",
	"demo_p6",
	"demo_p7",
	"demo_p8",
	"demo_p9",
	"demo_b1",
	"demo_b2",
	"demo_b3",
	"demo_b4",
	"demo_b5",
	"demo_b6",
	"aviso_mano_izq",
	"aviso_mano_der",
	"aviso_manos",
	"inicio_elige",
]

const INICIO_TITULO: String = "Crochet RV"
const INICIO_INDICACION: String = "Siéntate frente a la mesa y mantén tus manos a la vista.\nToca Empezar, o elige una lección."
const INICIO_SEGURIDAD: String = "Usa el visor con un adulto cerca y con espacio libre a tu alrededor.\nSi te sientes mal, quítate el visor y descansa."

# Aviso cuando el visor deja de ver una mano que el paso necesita.
const AVISO_MANOS: Dictionary = {
	"izq": "No veo tu mano izquierda\nPonla frente a ti para seguir. Tu avance está guardado",
	"der": "No veo tu mano derecha\nPonla frente a ti para seguir. Tu avance está guardado",
	"ambas": "No veo tus manos\nPonlas frente a ti para seguir. Tu avance está guardado",
}

# Consejo según la corrección que más se repitió. Se busca por el comienzo de la clave del error.
const CONSEJOS: Dictionary = {
	"corr_parte_plana": "Consejo: toma el ganchillo por la parte plana, con pulgar e índice.",
	"corr_junta_plana": "Consejo: toma el ganchillo por la parte plana, con pulgar e índice.",
	"corr_levanta_gancho": "Consejo: levanta un poco el ganchillo para mover mejor la muñeca.",
	"corr_dedo_medio": "Consejo: apoya el dedo medio debajo del mango; así no se te mueve.",
	"corr_punta_izquierda": "Consejo: gira la muñeca para que la punta mire a tu otra mano.",
	"corr_gira_palma": "Consejo: mantén la palma izquierda hacia ti para ver por dónde va la lana.",
	"corr_levanta_indice": "Consejo: estira el índice izquierdo; él lleva la lana.",
	"corr_t_estira": "Consejo: estira el índice izquierdo; él mantiene tensa la lana.",
	"corr_t_levanta": "Consejo: estira el índice izquierdo; él mantiene tensa la lana.",
	"corr_t": "Consejo: sujeta la lana con meñique y anular, y pellizca el tejido con pulgar y medio.",
	"corr_baja_dedos": "Consejo: dobla juntos meñique, anular y medio para sujetar la lana.",
	"corr_abre_pulgar": "Consejo: separa el pulgar y el índice, en forma de L.",
	"corr_desde_atras": "Consejo: pasa la lana despacio, un dedo a la vez.",
	"corr_detras_indice": "Consejo: la lana va por detrás del índice, no por delante.",
	"nudo_paso_1": "Consejo: apoya la lana justo en la yema del índice.",
	"nudo_paso_2": "Consejo: da la vuelta completa hasta que la lana se cruce.",
	"nudo_paso_3": "Consejo: sujeta firme el cruce con pulgar e índice.",
	"nudo_paso_4": "Consejo: apunta la punta al centro del lazo antes de meterla.",
	"nudo_paso_5": "Consejo: pasa el gancho por detrás de la hebra antes de jalar.",
	"nudo_paso_6": "Consejo: saca la hebra por dentro del lazo, sin soltar el cruce.",
	"nudo_paso_7": "Consejo: pellizca las dos hebras juntas, debajo del nudo.",
	"nudo_paso_8": "Consejo: jala las dos hebras hacia abajo, despacio y sin soltarlas.",
	"hebra_escapada": "Consejo: pasa el gancho por detrás de la hebra antes de jalar.",
	"lazada": "Consejo: en la lazada, la punta va por debajo de la hebra y sube por detrás.",
	"sin_ganchillo": "Consejo: no sueltes el ganchillo mientras jalas la hebra.",
}
const CONSEJO_GENERAL: String = "Consejo: hazlo despacio y mira el cuadro «Así se hace»."
const CONSEJO_SIN_ERRORES: String = "¡Vas muy bien! Sigue practicando."
const CONSEJO_LISTO: String = "¡Excelente coordinación ojo-mano! Ya estás listo para probar con lana real."
