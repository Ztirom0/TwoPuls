extends RefCounted

# The host locks the first deadline. Pending mouse choices can be corrected
# until the second vote arrives. A jump is a separate action.
const WINDOW_MS := 1100
const RESULT_MS := 570
const NONE := 0
const LEFT := 1
const RIGHT := 2
const LEAP := 3
enum Result { IDLE, WAITING, MATCH, CONFLICT, TIMEOUT, MOVED }
var votes := [NONE, NONE]
var state := Result.IDLE
var target := -1
var deadline := 0
var interval := WINDOW_MS
var remaining := 0.0

func clear() -> void:
	votes.fill(NONE)
	state = Result.IDLE
	remaining = 0.0
	target = -1
	deadline = 0

func update(now: int) -> void:
	if state == Result.WAITING:
		remaining = clampf(float(deadline - now) / interval, 0, 1)
		if now > deadline:
			state = Result.TIMEOUT
			deadline = now + RESULT_MS
	elif state != Result.IDLE and now > deadline:
		clear()

func press(player: int, hand: int, focus: int, now: int, window: int = WINDOW_MS) -> int:
	update(now)
	if player not in [0,1] or hand not in [LEFT,RIGHT,LEAP]:
		return NONE
	if state != Result.WAITING:
		clear()
		votes[player] = hand
		target = focus
		state = Result.WAITING
		interval = maxi(1,window)
		deadline = now + interval
		remaining = 1.0
	elif votes[player] != NONE:
		if votes[player] in [LEFT,RIGHT] and hand in [LEFT,RIGHT] and votes[player]!=hand:
			votes[player] = hand
			target = focus
	else:
		votes[player] = hand
		deadline = now + RESULT_MS
		remaining = 0
		if votes[0] != votes[1]:
			state = Result.CONFLICT
		elif focus != target:
			state = Result.MOVED
		else:
			state = Result.MATCH
			return hand
	return NONE
