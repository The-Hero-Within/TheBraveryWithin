class_name UILayoutConstants
extends RefCounted

## Base viewport (`project.godot` display/window/size).
const DESIGN_SIZE: Vector2 = Vector2(640, 360)

const SCREEN_MARGIN: int = 4

const MENU_FOOTER_MARGIN: Vector2 = Vector2(8, 8)
const MENU_VBOX_SEPARATION: int = 8
const MENU_BUTTON_PLAY_SIZE: Vector2 = Vector2(132, 46)
const MENU_BUTTON_ARCADE_SIZE: Vector2 = Vector2(132, 40)
const MENU_FOOTER_ICON_SEPARATION: int = 6

## Single battle zoom for intro walk + combat (no punch on fight start).
const BATTLE_CAMERA_ZOOM: Vector2 = Vector2(1.45, 1.45)
const INTRO_CAMERA_ZOOM: Vector2 = BATTLE_CAMERA_ZOOM
const ENCOUNTER_CAMERA_ZOOM: Vector2 = BATTLE_CAMERA_ZOOM
const BATTLE_CAMERA_OFFSET: Vector2 = Vector2(40, -35)
const BATTLE_CAMERA_Y_OFFSET: float = BATTLE_CAMERA_OFFSET.y
## Fraction of the way from saved `game.tscn` camera pos toward the active actor (small ease).
const BATTLE_CAMERA_TURN_BLEND: float = 0.15
const BATTLE_CAMERA_EASE_SECONDS: float = 0.35
const BATTLE_SPRITE_SCALE: float = 1.0

## Battle HUD geometry lives in `BattleHudLayout.gd` (locked to `Scenes/BattleUI.tscn`).