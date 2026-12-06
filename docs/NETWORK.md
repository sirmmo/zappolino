# Online play: who decides what

Zappolino 1325 plays online on Lilienstern's realtime rooms (`wss://lilienstern.fantasymaps.org/rt`,
the server in `sirmmo/lilienstern`, `crates/lilienstern-realtime`; its protocol is that repository's
`docs/REALTIME.md`). The game needs no server of its own and no change to that one:
`src/net/realtime.gd` speaks the same JSON as `web/realtime/realtime.js`, over Godot's
`WebSocketPeer` (in a browser, the browser's own WebSocket, so the server sees the page's origin:
`https://ingmmo.com`, `https://*.itch.zone` and `https://*.builds.wavedashcdn.com` are already
allowed).

## The pieces

| What | How | Who decides |
|---|---|---|
| Where a fighter is (position, heading, speed, pavise planted, sprinting) | the **state channel**, 10 a second; the host's state also carries every computer fighter, packed (`b: [[id, x·10, z·10, h·100, v·10, flags], ...]`) | its owner: the player's browser, or the host for computer fighters |
| Picking up the bucket | a **claim** on `bucket:<n>` (n = the bucket's generation, bumped whenever it is let go) | the **server**: first to ask wins |
| An attack (a blow, a bolt) | an ordered **event** `atk` from the attacker's owner, with where it stood and faced (and a bolt's direction) | the **host** judges it |
| A hit, a block, a fall, the carrier dropping the bucket | event `hit` | the **host** (the referee); hits from anyone else are ignored |
| A pass, putting the bucket down | events `pass`, `drop` | the carrier's owner, checked against the event order |
| The bucket going back to its well, a goal, the end of the match | events `ret`, `goal`, `end` | the **host** |
| The rally's healing | event `rally` from the standard-bearer's owner, then `heal` | the **host** picks who was near |
| Choosing a fighter for the next life | event `cls` | the player |
| The room's rules | the room's `meta` (shown in the lobby), then the `start` event | the **host** |
| The match itself | event `start`: rules, roster, seed, the server time it begins | the **host** |
| Someone joins mid-match / leaves | the server's `join` / `leave` events; the host answers a join with `enlist` (the newcomer takes a computer fighter's place); a leaver's fighter becomes the host's computer fighter | server, then host |
| The clock | `ping`/`pong`, offset from the three shortest round trips | the server |

Everything shared (hit points, falls, the bucket, the score, the end) is **built by every browser
from the same ordered events**, with the same rules (`src/core/sim.gd`, `apply()`), so every
browser agrees without sending the state itself. `tests/net_match.gd` runs a real match through a
real server with two clients and checks that they agree on the score, the winner, the bucket's
state and generation, every fighter's hit points and falls, and every tally.

Two details make the agreement exact:

* **Events are judged by their timestamps.** Whether a fighter is back from a fall, whether a
  thrown bucket has landed, whether the match has begun: all of that is decided from the server's
  timestamp of the event being applied, never from when it happened to arrive. Each browser's own
  clock only moves those things along for the display, and online it waits 450 ms past the moment
  first, so a late event is still judged by the same state everywhere.
* **A claim that turns out invalid is spent for everyone** (the bucket moves to its next
  generation), so a refused pickup cannot leave the bucket stuck.

## The trade-offs, honestly

**Latency.** A player's own movement is immediate (it is theirs to decide), and they see their own
swing at once. Whether it hit is decided by the host: the `atk` event goes player → server → host,
the host's `hit` goes host → server → everyone. With the server in Europe that is typically
50–200 ms before the victim staggers and the hit points drop. The host looks back `REWIND_MS`
(150 ms) for the positions it judges against (lag compensation), so a blow aimed at what the
attacker saw usually lands. Others are drawn 110 ms in the past, interpolated, so they move
smoothly; the price is that you see them a tenth of a second late. Picking up the bucket costs one
round trip to the server (the claim), and two players reaching it together are settled fairly by
whoever's claim arrived first. The host's own blows and its computer fighters' have no network
delay at all: hosting is a small advantage.

**Cheating.** Each browser moves its own fighter, so a modified browser could walk fast, through
walls, or teleport onto the bucket; the host checks nothing about movement beyond what the map
allows when it judges (a blow must be within reach of where the victim was, a goal needs the
carrier inside the goal on the host's screen). Damage, cooldowns, who may carry, who is down, the
bucket's generation and the score are all checked against the rules by every browser, so a
modified client cannot invent hits, heal itself, score from afar or claim a bucket for someone
else's fighter: only the host's events count for those. The host, though, is trusted: a modified
host can referee unfairly. That is acceptable for rooms among friends (the host is whoever opened
the room); a public competitive game would need the referee on a server, which would mean
running the game on Lilienstern's server, a change this game avoids.

**Host leaving.** When the host leaves, the server names the next host (the longest present); the
next `host` event tells every browser, and from then on the new host's browser moves the computer
fighters (from where they last were) and referees. Nothing shared is lost, since everyone holds the
same events.

**Traffic.** Measured in `tests/net_match.gd` (two people, four computer fighters, a minute): about
1.5 kB/s down and 1.5 kB/s up for the host, less for the other. The interest radius (`sub`) is not
used: the fields are small and everyone sees everyone.

## Limits respected

States are at most 512 bytes (the host's list of up to 16 computer fighters packs into about
450), at most 10 a second; events stay well under 20 a second per player; the room keeps 6,000
events, enough for a long match, so a late joiner replays the whole match quietly (no sounds or
messages for events older than three seconds) and then plays on.
