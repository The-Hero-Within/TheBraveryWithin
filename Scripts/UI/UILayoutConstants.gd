class_name UILayoutConstants
extends RefCounted

## Base viewport (`project.godot` display/window/size).
const DESIGN_SIZE: Vector2 = Vector2(960, 540)

const SCREEN_MARGIN: int = 4

const MENU_FOOTER_MARGIN: Vector2 = Vector2(8, 8)
const MENU_VBOX_SEPARATION: int = 8
const MENU_BUTTON_PLAY_SIZE: Vector2 = Vector2(264, 92)
const MENU_BUTTON_ARCADE_SIZE: Vector2 = Vector2(264, 80)
const MENU_FOOTER_ICON_SEPARATION: int = 6

## 1 art pixel = 2 canvas pixels, matching UI_Bottom_nobuttons 480×76 drawn at 960×152.
const ART_SCALE: float = 2.0

## Single battle zoom for intro walk + combat (no punch on fight start).
## Zoom 2 draws world art at the same 2× as UI on the 960×540 canvas.
const BATTLE_CAMERA_ZOOM: Vector2 = Vector2(ART_SCALE, ART_SCALE)
const INTRO_CAMERA_ZOOM: Vector2 = BATTLE_CAMERA_ZOOM
const ENCOUNTER_CAMERA_ZOOM: Vector2 = BATTLE_CAMERA_ZOOM
const BATTLE_CAMERA_OFFSET: Vector2 = Vector2(40, -35)
const BATTLE_CAMERA_Y_OFFSET: float = BATTLE_CAMERA_OFFSET.y
## Fraction of the way from saved `game.tscn` camera pos toward the active actor (small ease).
const BATTLE_CAMERA_TURN_BLEND: float = 0.15
const BATTLE_CAMERA_EASE_SECONDS: float = 0.35
## World sprites stay at native size; camera zoom applies the shared 2× art scale.
const BATTLE_SPRITE_SCALE: float = 1.0
## Finished Sheriff frames are 64×64. Smaller monster placeholders scale up to that world size.
const SHERIFF_FRAME_SIZE: float = 64.0

## Battle HUD geometry lives in `BattleHudLayout.gd` (locked to `Scenes/BattleUI.tscn`).