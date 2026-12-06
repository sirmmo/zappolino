class_name Bus
extends RefCounted
## The ordered stream of events the simulation is built on, offline: what the realtime server
## does online (src/net/netbus.gd), done in place. Every event gets the next sequence number and
## the clock's time, and is applied in that order; a claim goes to the first who asks.
## Tests use send_as/claim_as to play several peers at once.

var me := 1
var host := 1
var t := 0            # the clock, in ms (online: the server's)
var seq := 0
var queue := []
var claims := {}
var sim = null        # the Sim it feeds
var log_events := false
var history := []


func now() -> int:
	return t


func advance(dt: float) -> void:
	t += int(round(dt * 1000.0))


func send(type: String, data: Dictionary) -> void:
	send_as(me, type, data)


func send_as(peer: int, type: String, data: Dictionary) -> void:
	seq += 1
	var ev := {"seq": seq, "ts": t, "from": peer, "type": type, "data": data}
	queue.append(ev)


func claim(res: String, data: Dictionary) -> void:
	claim_as(me, res, data)


func claim_as(peer: int, res: String, data: Dictionary) -> void:
	if claims.has(res):
		return
	claims[res] = peer
	send_as(peer, "claim", {"res": res, "data": data})


## Is this side the referee (the room's host)?
func is_host() -> bool:
	return me == host


## Hands the waiting events to the simulation, in order (events sent while applying go last).
func flush() -> void:
	var guard := 0
	while not queue.is_empty() and guard < 10000:
		guard += 1
		var ev: Dictionary = queue.pop_front()
		if log_events:
			history.append(ev)
		if sim != null:
			sim.apply(ev)
