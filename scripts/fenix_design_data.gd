class_name FenixDesignData
extends RefCounted
## Datos narrativos y de progresion del documento de diseno.
## Las escenas finales pueden consumir estas estructuras sin duplicar lore en
## scripts de combate, mapas o jefes provisionales.

const HERO_ORIGIN := {
	"former_role": "Cazarrecompensas especializada en mafias, sindicatos criminales y clanes Yakuza",
	"skills": ["precision", "reflejos", "daga", "disciplina bajo presion", "combate musical"],
	"turning_point": "Posesion directa por el espiritu del Fenix y despertar de su lugar en la profecia",
	"mission": "Combatir demonios, bestias y fuerzas oscuras para devolver la paz y el orden",
}

const CODA_ROLE := {
	"rhythm": "Monitorea el pulso musical y estabiliza el flujo del combo",
	"readiness": "Avisa cuando Detonacion Fenix y Fenix Ascendente estan listas",
	"radar": "Detecta hordas, unidades pesadas, minijefes y jefes",
	"assistance": "Recomienda ventanas vulnerables y recursos de area",
}

const MAIN_ANTAGONIST := {
	"name": "Randall Flagg",
	"nature": "Entidad cosmica maligna que recorre libremente el cosmos",
	"purpose": "Hacer dano, corromper y sembrar el mal",
	"influence": "Proyecta horrores, bestias, espectros y figuras demoniacas a traves de los actos",
}

const ACT_VI_MINIBOSS := {
	"name": "Soldado Fenix",
	"relationship": "Antiguo companero del bando de la Agente Fenix",
	"state": "Poseido y corrompido por las fuerzas de Randall Flagg",
	"theme": "Corrupcion contra resistencia nacidas de la misma llama",
	"resolution": "Recupera brevemente la lucidez al caer antes del enfrentamiento final",
}

const ACT_REWARDS := {
	"act_1_mid": "detonation",
	"act_1_boss": "tactical_headphones",
	"act_2_boss": "propulsor_boots",
	"act_2_3_secret": "reinforced_suit",
	"act_3_boss": "resonant_dagger",
	"act_4_boss": "fireproof_bracers",
	"act_5_hidden_altar": "phoenix_overload",
}
