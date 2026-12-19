class_name UILayoutConstants
extends RefCounted

## Base viewport (`project.godot` display/window/size).
const DESIGN_SIZE: Vector2 = Vector2(640, 360)

## Outer safe margin from viewport edges (battle HUD).
const SCREEN_MARGIN: int = 4

## Main menu footer inset from bottom-right.
const MENU_FOOTER_MARGIN: Vector2 = Vector2(8, 8)

const MENU_VBOX_SEPARATION: int = 8
const MENU_BUTTON_PLAY_SIZE: Vector2 = Vector2(132, 46)
const MENU_BUTTON_ARCADE_SIZE: Vector2 = Vector2(132, 40)
const MENU_FOOTER_ICON_SEPARATION: int = 6

## Battle bottom strip (`UI_Bottom_nobuttons.png` native size).
const BOTTOM_BAR_SIZE: Vector2 = Vector2(480, 76)
const BOTTOM_BAR_INNER_MARGIN: int = 6

## Left holster column (`UI_Holster.png`).
const HOLSTER_PANEL_SIZE: Vector2 = Vector2(69, 144)
const HOLSTER_INNER_MARGIN: int = 10

const ACTION_BUTTON_SIZE: Vector2 = Vector2(58, 23)
const ACTION_VBOX_SEPARATION: int = 2
const PORTRAIT_FRAME_SIZE: int = 40
const BAR_MIN_HEIGHT: int = 8
const STATUS_COLUMN_MIN_WIDTH: int = 104
const ACTIONS_COLUMN_MIN_WIDTH: int = 64

## Battle camera (640×360 viewport). Godot Camera2D: zoom < 1 = wider / more world visible.
## Bryson wide framing: full fight line + headroom above bottom HUD (~90px).
const BATTLE_CAMERA_ZOOM: Vector2 = Vector2(0.65, 0.65)
const INTRO_CAMERA_ZOOM: Vector2 = Vector2(0.72, 0.72)
const DIALOGUE_CAMERA_ZOOM: Vector2 = Vector2(0.82, 0.82)
## Sheriff idle frames are 64×64 (Updated walk sheet); ~0.45 keeps ~19px on screen at battle zoom.
const BATTLE_SPRITE_SCALE: float = 0.45
const BATTLE_CAMERA_Y_OFFSET: float = -28.0