class_name BenchHelper
extends RefCounted

## Test shortcut for the Salvage Press: bank every relic and confirm, which is what
## surfacing did before the workbench existed.


static func bank_all_loop(loop: RunLoop) -> bool:
	if loop.phase != RunLoop.Phase.WORKBENCH:
		return false
	for i in loop.workbench.relic_count():
		loop.workbench.bank(i)
	return loop.confirm_workbench()


## Gets past whatever follows a surfacing: the press (bank everything, confirm) or,
## with an empty backpack, the intermission's CONTINUE.
static func proceed(session: GameSession) -> bool:
	if session.has_workbench():
		session.bank_undecided()
		return session.confirm_workbench()
	return session.continue_from_intermission()
