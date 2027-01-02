shader_type canvas_item;

// Shows a quarter-circle bar up to `fill`, measured from the bottom edge
// counter-clockwise around the texture's bottom-left corner.
uniform float fill : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float turn = atan(1.0 - UV.y, UV.x) / (PI * 0.5);
	if (turn > fill) {
		COLOR.a = 0.0;
	}
}
