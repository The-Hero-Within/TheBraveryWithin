class_name BattleItemData
extends Resource

## One battle item the party can own.

@export var id: String = ""
@export var display_name: String = ""
## Shown in the inventory when the cursor is on the item.
@export var description: String = ""
## Drawn in the item's inventory slot. Without one the slot shows the first letters of the name.
@export var icon: Texture2D
## Can only be used on the character whose turn it is.
@export var self_only: bool = false
