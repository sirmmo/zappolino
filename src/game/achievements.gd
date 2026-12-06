class_name Achievements
extends Node
## Achievements through openachievements (vendored in web/vendor/openachievements, started by the
## page): Godot calls window.openachievements through JavaScriptBridge. Italian titles come from
## the page's localize() (web/shell.html), from the same list as here. Elsewhere (native, tests)
## nothing is reported. IDs, Italian and English titles and descriptions:
const LIST := [
	["LA_SECCHIA_E_NOSTRA", "La secchia è nostra!", "The bucket is ours!", "Porta la secchia al tuo campo.", "Carry the bucket to your camp."],
	["PASSERINO", "Passerino", "Passerino", "Vinci «Zappolino 1325» con Modena, in minor numero.", "Win \"Zappolino 1325\" as Modena, outnumbered."],
	["MOCK_EPIC", "Eroicomico", "Mock-epic", "Cadi due volte con la secchia in mano, poi portala a casa lo stesso.", "Fall twice carrying the bucket, then bring it home anyway."],
	["PORTA_SAN_FELICE", "Porta San Felice", "Porta San Felice", "Vinci «La corsa alla secchia» con Modena.", "Win \"The race for the bucket\" as Modena."],
	["PRATI_DI_SALETTO", "I Prati di Saletto", "The Prati di Saletto", "Tieni il campo con Bologna in «Zappolino 1325».", "Hold the field as Bologna in \"Zappolino 1325\"."],
	["ELENA", "Elena in una secchia", "Helen in a bucket", "Passa la secchia a un compagno che la porta a casa.", "Pass the bucket to an ally who brings it home."],
	["CAPPONE", "Era un cappone", "It was a capon", "Da fante, atterra un cavaliere.", "On foot, knock down a knight."],
	["PAVESE", "Il pavese dipinto", "The painted pavise", "Para cinque verrette in una partita.", "Block five bolts in one match."],
	["BALESTRA", "Verretta al portatore", "A bolt for the carrier", "Da balestriere, atterra chi porta la secchia.", "As a crossbowman, knock down the bucket's carrier."],
	["GONFALONE", "Il gonfalone", "The standard", "Rinfranca quattro compagni con un solo richiamo.", "Restore four allies with a single rally."],
	["PALIO", "Il palio sotto le mura", "The palio under the walls", "Vinci «La Secchia» senza subire una secchia (almeno 3–0).", "Win \"The Bucket\" without conceding one (at least 3–0)."],
	["IN_COMPAGNIA", "In compagnia", "In company", "Finisci una partita online.", "Finish an online match."],
]

var done := {}


func _ready() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.zapLang = '%s'" % I18n.lang, true)


func unlock(id: String) -> void:
	if done.has(id):
		return
	done[id] = true
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { window.openachievements && window.openachievements.unlock('%s') } catch (e) {}" % id, true)


func add(stat: String, n: int) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { window.openachievements && window.openachievements.add('%s', %d) } catch (e) {}" % [stat, n], true)


## Opens the list over the game (web); false when there is none.
func show_list() -> bool:
	if not OS.has_feature("web"):
		return false
	var ok: Variant = JavaScriptBridge.eval("!!(window.openachievements && (window.openachievements.showList ? (window.openachievements.showList(), 1) : (window.openachievements.toggleList(), 1)))", true)
	return ok == true
