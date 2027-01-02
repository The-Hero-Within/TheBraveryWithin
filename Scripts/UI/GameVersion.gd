class_name GameVersion
extends RefCounted

## Pre-Alpha version shown in the bottom-left marker, and used to name builds.
## Format after V is OFFICIAL.UPDATE.PATCH:
## - OFFICIAL is the official version, 1 to 99.
## - UPDATE goes up by 1 for each major content update or gameplay change. It is one
##   digit and always shown, even when 0. Past 9 it rolls to 0 and carries 1 to OFFICIAL.
## - PATCH goes up by 1 for each small bug or content patch. It can be two digits and
##   is left out when 0. Past 99 it rolls to 0 and carries 1 to UPDATE.

const PREFIX := "Pre-Alpha V"
const OFFICIAL := 1
const UPDATE := 5
const PATCH := 0


static func display_text() -> String:
	return "%s %s" % [PREFIX, number_text()]


static func number_text() -> String:
	return format_blocks(OFFICIAL, UPDATE, PATCH)


static func format_blocks(official: int, update: int, patch: int) -> String:
	var carried: Array[int] = carry_blocks(official, update, patch)
	if carried[2] == 0:
		return "%d.%d" % [carried[0], carried[1]]
	return "%d.%d.%d" % carried


static func carry_blocks(official: int, update: int, patch: int) -> Array[int]:
	update += int(patch / 100)
	official += int(update / 10)
	return [official % 100, update % 10, patch % 100]
