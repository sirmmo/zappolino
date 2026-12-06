class_name I18n
## The game's words, in Italian (the default) and English. t("key") in the current language;
## t("key", [a, b]) fills %s in order.

static var lang := "it"

const S := {
	"title": ["Zappolino 1325", "Zappolino 1325"],
	"subtitle": ["La secchia rapita", "The stolen bucket"],
	"play": ["Gioca", "Play"],
	"online": ["Online", "Online"],
	"rules": ["Regole", "Rules"],
	"history": ["Storia", "History"],
	"reference": ["Riferimento storico", "Historical note"],
	"prev": ["‹ Indietro", "‹ Back"],
	"next": ["Avanti ›", "Next ›"],
	"achievements": ["Traguardi", "Achievements"],
	"options": ["Opzioni", "Options"],
	"credits": ["Crediti", "Credits"],
	"back": ["Indietro", "Back"],
	"start": ["Alla battaglia!", "To battle!"],
	"again": ["Ancora", "Again"],
	"menu": ["Menu", "Menu"],
	"resume": ["Riprendi", "Resume"],
	"quit_match": ["Lascia il campo", "Leave the field"],
	"language": ["Lingua", "Language"],
	"lang_name": ["Italiano", "English"],

	"mode": ["Modalità", "Mode"],
	"mode_secchia": ["La Secchia", "The Bucket"],
	"mode_secchia_d": ["Una secchia sola, a un pozzo a metà campo. Chi la prende la porta al proprio campo, mentre tutti danno la caccia a chi la porta.",
		"One bucket at a well mid-field. Whoever takes it carries it to their own camp, while everyone hunts the carrier."],
	"mode_zappolino": ["Zappolino 1325", "Zappolino 1325"],
	"mode_zappolino_d": ["Lo scenario storico: Modena, in minor numero, attacca per le colline; Bologna tiene il campo. Modena deve raggiungere il pozzo di Bologna e riportare la secchia.",
		"The historical scenario: outnumbered Modena attacks across the hills; Bologna holds the field. Modena must reach Bologna's well and bring the bucket back."],
	"mode_corsa": ["La corsa alla secchia", "The race for the bucket"],
	"mode_corsa_d": ["L'inseguimento fin sotto le mura di Bologna: prendi la secchia al pozzo davanti a Porta San Felice e riportala verso Modena.",
		"The pursuit to Bologna's walls: take the bucket from the well before Porta San Felice and carry it back toward Modena."],

	"team": ["Schieramento", "Side"],
	"bologna": ["Bologna", "Bologna"],
	"modena": ["Modena", "Modena"],
	"bolognesi": ["i Bolognesi", "the Bolognese"],
	"modenesi": ["i Modenesi", "the Modenese"],
	"class": ["Combattente", "Fighter"],
	"cls_cavaliere": ["Cavaliere", "Knight"],
	"cls_balestriere": ["Balestriere", "Crossbowman"],
	"cls_pavesaro": ["Pavesaro", "Pavise-bearer"],
	"cls_fante": ["Fante", "Spearman"],
	"cls_alfiere": ["Alfiere", "Banner-bearer"],
	"cls_cavaliere_d": ["A cavallo: veloce, la carica colpisce forte. Non prende la secchia stando in sella (se non lo permettono le regole).",
		"Mounted: fast, and the charge hits hard. Cannot take the bucket while in the saddle (unless the rules allow it)."],
	"cls_balestriere_d": ["Tira verrette da lontano; ricarica lenta. Le colline fermano i dardi.", "Shoots bolts from afar; slow to reload. Hills stop bolts."],
	"cls_pavesaro_d": ["Il grande pavese dipinto ferma le verrette e quasi tutti i colpi, se piantato davanti a sé.", "The great painted pavise stops bolts and most blows when planted in front."],
	"cls_fante_d": ["Lancia lunga: buona portata, colpo doppio contro i cavalli.", "Long spear: good reach, double damage against horses."],
	"cls_alfiere_d": ["Il gonfalone incoraggia i vicini (più svelti, meno feriti); il richiamo li rinfranca.", "The standard heartens those near (faster, less hurt); the rally call restores them."],

	"preset": ["Regole preimpostate", "Presets"],
	"preset_classica": ["Classica", "Classic"],
	"preset_arcade": ["Arcade", "Arcade"],
	"preset_storica": ["Storica", "Historical"],
	"preset_mischia": ["Mischia", "Melee"],
	"preset_caos": ["Caos", "Chaos"],
	"preset_custom": ["Personalizzata", "Custom"],
	"group_match": ["Partita", "Match"],
	"group_bucket": ["La secchia", "The bucket"],
	"group_classes": ["Combattenti", "Fighters"],
	"group_combat": ["Combattimento", "Combat"],
	"group_land": ["Il terreno", "The land"],
	"r_team_size": ["Combattenti per parte", "Fighters per side"],
	"r_bots": ["Combattenti del computer nei posti vuoti", "Computer fighters fill empty places"],
	"r_bot_level": ["Bravura del computer", "Computer skill"],
	"r_bot_level_0": ["Reclute", "Recruits"],
	"r_bot_level_1": ["Milizia", "Militia"],
	"r_bot_level_2": ["Veterani", "Veterans"],
	"r_time_limit": ["Durata (minuti, 0 = senza)", "Length (minutes, 0 = none)"],
	"r_score_limit": ["Secchie per vincere", "Buckets to win"],
	"r_historic_numbers": ["Numeri storici: Modena in minor numero (scenari)", "Historical numbers: Modena outnumbered (scenarios)"],
	"r_attacker_waves": ["Ondate: chi attacca torna in campo in metà tempo (scenari)", "Waves: attackers return in half the time (scenarios)"],
	"r_carry_slow": ["La secchia rallenta chi la porta", "The bucket slows its carrier"],
	"r_carrier_unarmed": ["Chi porta la secchia non usa l'arma", "The carrier cannot use their weapon"],
	"r_pass": ["Passaggi della secchia", "Passing the bucket"],
	"r_drop": ["Posare la secchia", "Dropping the bucket"],
	"r_bucket_return": ["La secchia abbandonata torna al pozzo", "A dropped bucket returns to its well"],
	"r_return_time": ["…dopo secondi", "…after seconds"],
	"r_knight_carry": ["I cavalieri portano la secchia (lenti)", "Knights may carry the bucket (slowly)"],
	"r_defender_saves": ["Negli scenari Bologna riporta al pozzo la secchia caduta toccandola", "In the scenarios Bologna takes a dropped bucket home by touching it"],
	"r_carrier_marker": ["Chi porta la secchia è segnato sulla mappa", "The carrier is marked on the map"],
	"r_class_cavaliere": ["Cavalieri", "Knights"],
	"r_class_balestriere": ["Balestrieri", "Crossbowmen"],
	"r_class_pavesaro": ["Pavesari", "Pavise-bearers"],
	"r_class_fante": ["Fanti", "Spearmen"],
	"r_class_alfiere": ["Alfieri", "Banner-bearers"],
	"r_respawn": ["Chi cade torna in campo", "The fallen come back"],
	"r_respawn_time": ["…dopo secondi", "…after seconds"],
	"r_friendly_fire": ["Fuoco amico", "Friendly fire"],
	"r_pavese_block": ["I pavesi parano", "Pavises block"],
	"r_banner_rally": ["Gonfaloni e richiamo", "Standards and the rally"],
	"r_spear_vs_horse": ["Lance contro cavalli", "Spears against horses"],
	"r_charge": ["Carica dei cavalieri", "Knights' charge"],
	"r_knockback": ["Spinte dei colpi", "Blows push back"],
	"r_sprint": ["Corsa (con fiato)", "Sprint (with stamina)"],
	"r_hills_slow": ["Le salite rallentano", "Climbs slow you down"],
	"r_rivers_slow": ["I fiumi rallentano", "Rivers slow you down"],
	"r_bolts_terrain": ["Le colline fermano le verrette", "Hills stop bolts"],
	"on": ["sì", "on"],
	"off": ["no", "off"],

	"hud_bologna": ["BOLOGNA", "BOLOGNA"],
	"hud_modena": ["MODENA", "MODENA"],
	"at_well": ["La secchia è al pozzo", "The bucket is at the well"],
	"carried_by": ["%s porta la secchia!", "%s carries the bucket!"],
	"you_carry": ["Hai la secchia! Portala al campo!", "You have the bucket! Take it to your camp!"],
	"you_carry_home": ["Hai la secchia! Portala verso Modena!", "You have the bucket! Carry it toward Modena!"],
	"on_ground": ["La secchia è a terra: torna al pozzo fra %d s", "The bucket is down: back at the well in %d s"],
	"on_ground_stays": ["La secchia è a terra", "The bucket is on the ground"],
	"flying": ["La secchia vola!", "The bucket flies!"],
	"goal": ["La secchia è dei %s!", "The bucket goes to %s!"],
	"saved": ["%s riporta la secchia al pozzo!", "%s takes the bucket back to the well!"],
	"returned": ["La secchia torna al pozzo.", "The bucket goes back to the well."],
	"fallen": ["Sei caduto! Torni in campo fra %d s", "You fell! Back in %d s"],
	"fallen_wait": ["Sei caduto! Torni alla prossima secchia", "You fell! Back at the next bucket"],
	"knocked": ["%s atterra %s", "%s knocks down %s"],
	"countdown": ["Pronti… %d", "Ready… %d"],
	"go": ["All'arme!", "To arms!"],
	"win": ["Vittoria!", "Victory!"],
	"lose": ["Sconfitta…", "Defeat…"],
	"draw": ["Pari e patta", "A draw"],
	"winner": ["Vince %s", "%s wins"],
	"time_up": ["Tempo scaduto", "Time is up"],
	"held": ["Bologna tiene il campo", "Bologna holds the field"],
	"choose_class": ["Scegli (1–5): ", "Choose (1–5): "],
	"next_class": ["Al ritorno: %s", "Next life: %s"],
	"keys_desktop": ["WASD muovi · mouse guarda · clic colpisci/tira · tasto destro para (pavese) · Maiusc corri · Q passa · F posa · R richiamo · 1–5 combattente · Tab punteggi · Esc pausa",
		"WASD move · mouse look · click strike/shoot · right button block (pavise) · Shift sprint · Q pass · F drop · R rally · 1–5 fighter · Tab scores · Esc pause"],
	"btn_attack": ["Colpisci", "Strike"],
	"btn_block": ["Para", "Block"],
	"btn_sprint": ["Corri", "Run"],
	"btn_pass": ["Passa", "Pass"],
	"btn_drop": ["Posa", "Drop"],
	"btn_rally": ["Richiamo", "Rally"],
	"scores": ["Punteggi", "Scores"],
	"stat_ko": ["atterrati", "knock-downs"],
	"stat_falls": ["cadute", "falls"],
	"stat_goals": ["secchie", "buckets"],
	"you": ["tu", "you"],
	"bot": ["computer", "computer"],
	"paused": ["Pausa", "Paused"],

	"opt_music": ["Musica", "Music"],
	"opt_sfx": ["Effetti", "Sounds"],
	"opt_quips": ["Versi del Tassoni", "Tassoni's lines"],
	"opt_minimap": ["Mappa", "Map"],
	"opt_shadows": ["Ombre", "Shadows"],
	"opt_sens": ["Sensibilità della visuale", "Look sensitivity"],
	"opt_invert": ["Visuale invertita", "Invert look"],
	"opt_aim": ["Mira assistita", "Aim assist"],
	"opt_quality": ["Dettaglio", "Detail"],

	"on_name": ["Il tuo nome", "Your name"],
	"on_create": ["Apri una stanza", "Open a room"],
	"on_join": ["Entra", "Join"],
	"on_code": ["Codice della stanza", "Room code"],
	"on_connecting": ["Collegamento…", "Connecting…"],
	"on_lost": ["Collegamento perso, riprovo…", "Connection lost, retrying…"],
	"on_room": ["Stanza %s", "Room %s"],
	"on_link": ["Copia il link", "Copy the link"],
	"on_copied": ["Link copiato", "Link copied"],
	"on_host": ["capo della stanza", "room host"],
	"on_players": ["In campo", "On the field"],
	"on_settings": ["Le regole del capo della stanza", "The host's rules"],
	"on_start": ["Si comincia!", "Begin!"],
	"on_wait_host": ["Aspetta che il capo della stanza cominci.", "Wait for the host to begin."],
	"on_err": ["Il server dice: %s", "The server says: %s"],
	"on_noroom": ["Nessuna stanza con quel codice.", "No room with that code."],
	"on_full": ["La stanza è piena.", "The room is full."],
	"on_net": ["Il server non risponde.", "The server does not answer."],
	"on_leave": ["Esci dalla stanza", "Leave the room"],
	"on_join_late": ["Entri a partita in corso: al prossimo ritorno sei in campo.", "Joining a match in progress: you take the field shortly."],

	"quip_open": ["", ""],
	"loading": ["Si sellano i cavalli…", "Saddling the horses…"],
	"credits_text": ["", ""],
}

## Tassoni's lines, verbatim from La secchia rapita (Wikisource, 1930 Laterza edition, ed. G. Rossi),
## with canto and stanza; an English gloss (ours) for the English game.
const QUOTES := [
	{"it": "Vorrei cantar quel memorando sdegno\nch’infiammò giá ne’ fieri petti umani\nun’infelice e vil Secchia di legno,\nche tolsero ai Petroni i Gemignani.",
		"en": "I would sing of that memorable rage / once kindled in fierce human breasts / by a wretched, worthless wooden Bucket / which the Gemignani took from the Petroni.", "ref": "I, 1", "on": "start"},
	{"it": "vedrai, s’al cantar mio porgi l’orecchia,\nElena trasformarsi in una secchia.",
		"en": "you shall see, if you lend my song an ear, / Helen turned into a bucket.", "ref": "I, 2", "on": "start"},
	{"it": "trovâr non lunge da la porta un pozzo;\ne una secchia calâr nuova d’abete\nper rinfrescarsi e discacciar la sete.",
		"en": "they found a well not far from the gate, / and let down a new bucket of fir / to cool off and drive away their thirst.", "ref": "I, 43", "on": "pickup"},
	{"it": "E Spinamonte, che la secchia presa\nper bere avea, spargendo l’acqua in terra\ne tagliando la fune ond’era appesa,\nse ne serví contro i nemici in guerra;",
		"en": "And Spinamonte, who had taken the bucket / to drink, spilling the water on the ground / and cutting the rope it hung from, / used it against his enemies in war;", "ref": "I, 46", "on": "pickup"},
	{"it": "Non fu rapita mai con piú fatica\nElena bella al tempo di Sadocco,\n[…]\nal par di quella secchia da un baiocco.",
		"en": "Fair Helen was never carried off / with more toil in Sadoc's day / […] / than that penny bucket.", "ref": "I, 48", "on": "carry"},
	{"it": "per veder quella secchia a la campagna,\ncredendosi che fosse una montagna.",
		"en": "to see that bucket out in the fields, / believing it to be a mountain.", "ref": "I, 56", "on": "goal"},
	{"it": "il nemico a seguirci ebbe due piedi,\ne noi quattro a fuggir, come tu vedi.",
		"en": "the enemy had two feet to chase us, / and we had four to flee, as you see.", "ref": "I, 60", "on": "fall"},
	{"it": "Ma la secchia fu subito serrata\nne la torre maggior dove ancora stassi,\nin alto per trofeo posta e legata\ncon una gran catena a’ curvi sassi;",
		"en": "But the bucket was locked away at once / in the great tower, where it still is, / set high as a trophy and bound / with a great chain to the curved stones;", "ref": "I, 63", "on": "win_modena"},
	{"it": "ch’era fuor de’ perigli un Sacripante,\nma ne’ perigli un pezzo di polmone.",
		"en": "out of danger he was a Sacripante, / but in danger a lump of lung.", "ref": "III, 12", "on": "fall"},
	{"it": "Spesso ammazzato avea qualche gigante,\ne si scopriva poi ch’era un cappone;",
		"en": "He had often slain some giant, / and then it turned out to be a capon;", "ref": "III, 12", "on": "ko"},
	{"it": "Avea ducento scrocchi in una schiera,\nmangiati da la fame e pidocchiosi;\nma egli dicea ch’eran duo mila, e ch’era\nuna falange d’uomini famosi:",
		"en": "He had two hundred scroungers in a troop, / eaten by hunger and lousy; / but he said they were two thousand, / a phalanx of famous men:", "ref": "III, 13", "on": "start"},
	{"it": "riserbando ne’ patti ai modanesi\nla secchia e ’l re de’ sardi ai bolognesi.",
		"en": "keeping in the treaty for the Modenese / the bucket, and the king of Sardinia for the Bolognese.", "ref": "XII, 77", "on": "end"},
	{"it": "ognun partí da la campagna rasa,\ne tornò lieto a mangiar l’oca a casa.",
		"en": "everyone left the levelled field / and went home happy to eat goose.", "ref": "XII, 78", "on": "end"},
	{"it": "crediate che l’istoria è bella e vera:\nma io non l’ho saputa raccontare.",
		"en": "believe that the story is fine and true: / but I did not know how to tell it.", "ref": "XII, 79", "on": "end"},
	{"it": "chi a cavallo, chi a piè per la campagna\nsi diedono a menar de le calcagna.",
		"en": "some on horseback, some on foot, across the fields / took to their heels.", "ref": "I, 39", "on": "fall"},
]


static func t(key: String, args: Array = []) -> String:
	var row: Variant = S.get(key)
	if row == null:
		return key
	var s: String = row[0] if lang == "it" else row[1]
	if not args.is_empty():
		s = s % args
	return s


static func team_name(team: int) -> String:
	return t("bologna") if team == Defs.BOLOGNA else t("modena")


static func cls_name(c: String) -> String:
	return t("cls_" + c)


## A Tassoni quote for an occasion ("start", "pickup", "fall", "goal", "end"...), as [text, ref].
static func quote(on: String, rng: RandomNumberGenerator) -> Array:
	var pool := []
	for q in QUOTES:
		if q["on"] == on:
			pool.append(q)
	if pool.is_empty():
		pool = QUOTES
	var q: Dictionary = pool[rng.randi() % pool.size()]
	var text: String = q["it"] if lang == "it" else q["en"] + "\n(" + q["it"].split("\n")[0] + " …)"
	return [text, "Tassoni, La secchia rapita, " + ("canto " if lang == "it" else "canto ") + q["ref"]]
