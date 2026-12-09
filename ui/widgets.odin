package ui

import rl "vendor:raylib"
import "core:strings"
import "core:fmt"

PADDING:f32: 10

Context :: struct {
	hot: int,
	active: int
}

button :: proc(ui: ^Context, id: int, pos: rl.Vector2, text: string) -> bool {
	text_c := strings.clone_to_cstring(text)
	font_size : i32 = 14
	measure := rl.MeasureTextEx(rl.GetFontDefault(), text_c, f32(font_size), 1.0)
	width : f32 = measure.x + 2 * PADDING
	height : f32 = measure.y + 2 * PADDING
	rec := rl.Rectangle{ pos.x, pos.y, width, height }
	if ui.active == id {
		rl.DrawRectangleRec(rec, rl.ORANGE)
	} else {
		rl.DrawRectangleRec(rec, rl.RED)
	}
	rl.DrawText(text_c, i32(pos.x + PADDING), i32(pos.y + PADDING), font_size, rl.BLACK)

	mouse_on_me := rl.CheckCollisionPointRec(rl.GetMousePosition(), rec)
	
	res := false
	if ui.active == id {
		if rl.IsMouseButtonReleased(rl.MouseButton.LEFT) {
			if ui.hot == id && mouse_on_me {res = true}
			ui.active = 0
		}
	} else if ui.hot == id {
		if rl.IsMouseButtonPressed(rl.MouseButton.LEFT) {
			ui.active = id
		}
	}
	if mouse_on_me { ui.hot = id }
	return res
}

label :: proc(id: int, pos: rl.Vector2, text: string, add_padding := false) {
	text_c := strings.clone_to_cstring(text)
	font_size : i32 = 14
	
	if add_padding {
		measure := rl.MeasureTextEx(rl.GetFontDefault(), text_c, f32(font_size), 1.0)
		width : f32 = measure.x + 2 * PADDING
		height : f32 = measure.y + 2 * PADDING
		rl.DrawText(text_c, i32(pos.x + PADDING), i32(pos.y + PADDING), font_size, rl.BLACK)
	} else {
		rl.DrawText(text_c, i32(pos.x), i32(pos.y), font_size, rl.BLACK)
	}
}

