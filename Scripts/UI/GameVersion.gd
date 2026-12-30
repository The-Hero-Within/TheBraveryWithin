class_name GameVersion
extends RefCounted

## Pre-Alpha version shown in the bottom-left marker.
## Format after V is three blocks. Drop a leading zero unless the block is 00,
## which displays as 0. A block that would pass 99 rolls to 00 and carries 1 left.

const PREFIX := "Pre-Alpha V"
const MAJOR := 1
const MINOR := 13
const PATCH := 2


static func display_text() -> String:
	return "%s %s" % [PREFIX, format_blocks(MAJOR, MINOR, PATCH)]


static func format_blocks(major: int, minor: int, patch: int) -> String:
	var carried: Array[int] = carry_blocks(major, minor, patch)
	return "%s.%s.%s" % [format_block(carried[0]), format_block(carried[1]), format_block(carried[2])]


static func format_block(value: int) -> String:
	var block: int = value % 100
	if block < 0:
		block += 100
	if block == 0:
		return "0"
	return str(block)


static func carry_blocks(major: int, minor: int, patch: int) -> Array[int]:
	var blocks: Array[int] = [major, minor, patch]
	for i in range(2, 0, -1):
		if blocks[i] > 99:
			var extra: int = int(blocks[i] / 100)
			blocks[i] = blocks[i] % 100
			blocks[i - 1] += extra
	if blocks[0] > 99:
		blocks[0] = blocks[0] % 100
	return blocks
