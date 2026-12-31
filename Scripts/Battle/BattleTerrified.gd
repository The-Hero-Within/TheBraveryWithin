class_name BattleTerrified
extends RefCounted

## Terrified replaces Afraid when a second Afraid source would apply.


static func should_replace_afraid(source_count: int) -> bool:
	return source_count >= 2
