package ui

import rl "vendor:raylib"
import "core:strings"
import "core:fmt"
import "core:unicode/utf8"

FONT_SIZE:f32
FONT: rl.Font
PADDING :f32: 10
INPUT_PAD_Y :: 5
INPUT_PAD_X :: 5
INPUT_PAD_CURSOR_THICKNESS :: 1
DROPDOWN_ITEM_PAD_LEFT :: 5

Context :: struct {
	hot: int,
	active: int
}

Button_Config :: struct {
	bg		: rl.Color,
	active	: rl.Color,
	hover	: rl.Color,
	text	: rl.Color
}

init_font :: proc(path: cstring, font_size: f32) {
	codepoints := make([]rune, 224)
	for i in 0..<224 {
		codepoints[i] = rune(i+32)
	}
	defer delete(codepoints)

	FONT = rl.LoadFontEx(path, i32(font_size), raw_data(codepoints), i32(len(codepoints)))
	FONT_SIZE = font_size
}

begin_frame :: proc (ui: ^Context) {
	ui.hot = 0
} 

button :: proc(ui: ^Context, id: int, pos: rl.Vector2, text: string, config := Button_Config{}) -> bool {
	text_col := config.text if config.text != {} else rl.WHITE
	hover_col := config.hover if config.hover != {} else rl.BLUE
	active_col := config.active if config.active != {} else rl.SKYBLUE
	bg_col := config.bg if config.bg != {} else rl.DARKBLUE
	text_c := strings.clone_to_cstring(text)
	measure := rl.MeasureTextEx(FONT, text_c, FONT_SIZE, 1.0)
	width : f32 = measure.x + 2 * PADDING
	height : f32 = measure.y + 2 * PADDING
	rec := rl.Rectangle{ pos.x, pos.y, width, height }
	
	switch {
	case ui.active == id:
		rl.DrawRectangleRec(rec, active_col)
	case ui.hot == id: 
		rl.DrawRectangleRec(rec, hover_col)
	case:
		rl.DrawRectangleRec(rec, bg_col)

	}
	rl.DrawTextEx(FONT, text_c, rl.Vector2{pos.x + PADDING, pos.y + PADDING}, FONT_SIZE, 1.0, text_col)

	mouse_on_me := mouse_over(rec)
	if mouse_on_me { ui.hot = id }
	
	res := false
	if ui.active == id {
		if rl.IsMouseButtonReleased(rl.MouseButton.LEFT) {
			if ui.hot == id && mouse_on_me {
				res = true
			}
			ui.active = 0
			// TODO(manu): tabulator with buttons not working
		}
	} else if ui.hot == id {
		if rl.IsMouseButtonPressed(rl.MouseButton.LEFT) {
			ui.active = id
		}
	}
	return res
}

label :: proc(pos: rl.Vector2, text: string, add_padding := false) {
	text_c := strings.clone_to_cstring(text)

	if add_padding {
		rl.DrawTextEx(FONT, text_c, rl.Vector2{pos.x + PADDING, pos.y + PADDING}, FONT_SIZE, 1.0, rl.BLACK)
	} else {
		rl.DrawTextEx(FONT, text_c, rl.Vector2{pos.x, pos.y}, FONT_SIZE, 1.0, rl.BLACK)
	}
}

toggle_switch :: proc(ui: ^Context, id: int, pos: rl.Vector2, enabled: ^bool) -> bool {
	PAD :f32: 3
	width, height :f32= 60, 30
	main := rl.Rectangle{ pos.x, pos.y, width, height }
	rl.DrawRectangleRec(main, rl.GRAY)

	switchy_x := enabled^ ? pos.x + PAD + (width/2) : pos.x + PAD
	switchy := rl.Rectangle{ switchy_x , pos.y + PAD, (width / 2) - 2 * PAD, height - (2* PAD)}
	
	if ui.active == id {
		rl.DrawRectangleRec(switchy, rl.SKYBLUE)
	} else {
		rl.DrawRectangleRec(switchy, rl.BLUE)
	}

	if mouse_over(main) {
		ui.hot = id
	}

	res := false
	if ui.active == id {
		if rl.IsMouseButtonReleased(.LEFT) {
	 		if ui.hot == id && mouse_over(main) {
	 			enabled^ = enabled^ ? false : true
				res = true
			}
			ui.active = 0
		}
	} else if ui.hot == id {
		if rl.IsMouseButtonPressed(.LEFT) {
			ui.active = id
		}
	}


	return res
}

checkbox :: proc(ui: ^Context, id: int, pos: rl.Vector2, text: string, enabled: ^bool) -> bool {
	PAD :f32: 3
	width :f32= 15
	main := rl.Rectangle{ pos.x, pos.y, width, width }
	
	rl.DrawRectangleLines(i32(pos.x), i32(pos.y), i32(width), i32(width), rl.BLACK)

	if enabled^ {
		rl.DrawRectangleRec({pos.x + PAD, pos.y + PAD, width - 2*PAD, width -2*PAD}, rl.BLACK)
	}

	if mouse_over(main) {
		ui.hot = id
	}

	res := false
	if ui.active == id {
		if rl.IsMouseButtonReleased(.LEFT) {
	 		if ui.hot == id && mouse_over(main) {
	 			enabled^ = enabled^ ? false : true
				res = true
			}
			ui.active = 0
		}
	} else if ui.hot == id {
		if rl.IsMouseButtonPressed(.LEFT) {
			ui.active = id
		}
	}

	return res
}

// TODO(manu):
// 1. First box height is not right
// 2. if it's above another control the dropdown item does not get chosen correctly
dropdown :: proc(ui: ^Context, id: int, pos: rl.Vector2, options: []string, placeholder: string, choice: ^Maybe(int)) -> bool {
	longest:rl.Vector2
	for opt in options {
		text_c := strings.clone_to_cstring(opt)
		len := rl.MeasureTextEx(FONT, text_c, FONT_SIZE, 1.0)
		if len.x > longest.x do longest = len
	}

	PAD, PAD_RIGHT : f32 : 10, 60
	width := PAD + longest.x + PAD_RIGHT
	height := 2*PAD + longest.y
	rl.DrawRectangleLines(i32(pos.x), i32(pos.y), i32(width), i32(height), rl.BLACK)
	c, ok := choice.?
	label({ pos.x + PAD, pos.y + PAD }, options[c] if ok else placeholder, false)


	if mouse_over({pos.x, pos.y, width, height}) && rl.IsMouseButtonPressed(.LEFT) {
		ui.active = ui.active == id ? 0 : id
	}

	{
		length := height/4
		mid := rl.Vector2{pos.x + width - (PAD_RIGHT/2), pos.y + (height/2) + (length/2)}
		left := rl.Vector2{mid.x - (length), mid.y - length}
		right := rl.Vector2{mid.x + (length), mid.y - length}
		rl.DrawLineEx(left, mid, 1.5, rl.BLACK)
		rl.DrawLineEx(right, mid, 1.5, rl.BLACK)
	}

	if ui.active == id {
		{

			// TODO(manu): use this. The items in the dropdown are like buttons
			// but they are not.
			// Width is the same
			// it needs to fire on click and not release
			// ...
			PAD_TOP, PAD_BETWEEN :f32: 5, 3
			offset := pos.y + height + PAD_TOP
			for opt, idx in options {
				item_height := longest.y + PAD_BETWEEN
				rec := rl.Rectangle{pos.x, offset, width, item_height}
				rl.DrawRectangleRec(rec, rl.ORANGE if mouse_over(rec) else rl.RED)
				label({pos.x + DROPDOWN_ITEM_PAD_LEFT, offset}, opt)
				offset = offset + item_height

				if rl.IsMouseButtonPressed(.LEFT) && mouse_over(rec) { 
					ui.active = 0
					choice^ = idx
					return true 
				}
			}
		}
	}

	return false
}

	// TODO(manu): move all constants to the top of the file
input :: proc(ui: ^Context, id: int, pos: rl.Vector2, width: f32, text: ^string) {
	// DRAW
	big_char :cstring = "Ä"
	height := rl.MeasureTextEx(FONT, big_char, FONT_SIZE, 1.0).y + 2 * INPUT_PAD_Y

	text_c := strings.clone_to_cstring(text^)
	text_len_measure := rl.MeasureTextEx(FONT, text_c, FONT_SIZE, 1.0)
	max_input_width := width - 2*INPUT_PAD_Y
	start_idx := 1
	for text_len_measure.x > max_input_width {
		substr, ok := strings.substring_from(text^, start_idx)
		if !ok do fmt.println("Could not substring from", start_idx)
		text_c = strings.clone_to_cstring(substr)
		text_len_measure = rl.MeasureTextEx(FONT, text_c, FONT_SIZE, 1.0)
		start_idx += 1
	}
	rl.DrawTextEx(FONT, text_c, rl.Vector2{pos.x + INPUT_PAD_X, pos.y + INPUT_PAD_Y}, FONT_SIZE, 1.0, rl.BLACK)

	switch {
	case ui.active == id:
		// draw cursor
		rl.DrawRectangleLines(i32(pos.x), i32(pos.y), i32(width), i32(height), rl.BLACK)
		if int(rl.GetTime() * 1.5) % 2 == 0 {
			rl.DrawRectangleRec({
				pos.x + INPUT_PAD_X + text_len_measure.x + 2,
				pos.y + INPUT_PAD_Y, 
				INPUT_PAD_CURSOR_THICKNESS, 
				height - 2 * INPUT_PAD_Y}, rl.BLACK)
		}
	case ui.hot == id:
		rl.DrawRectangleLines(i32(pos.x), i32(pos.y), i32(width), i32(height), rl.DARKGRAY)
		rl.DrawRectangleRec( {pos.x, pos.y, width, height}, rl.GRAY )
	case:
		rl.DrawRectangleLines(i32(pos.x), i32(pos.y), i32(width), i32(height), rl.BLACK)
	}


	rec := rl.Rectangle({pos.x, pos.y, width, height})
	// LOGIC
	if mouse_over(rec) do ui.hot = id

	switch {
	case ui.active == id:
		if rl.IsKeyPressed(.BACKSPACE) {
			substr, _ := strings.substring_to(text^, utf8.rune_count(text^) - 1)
			text^ = fmt.tprint(substr)
		}
		
		input := rl.GetCharPressed()
		if input != 0 {
			// feed it back to the text and render it
			input_str := utf8.runes_to_string([]rune{input})
			text^ = fmt.tprintf("%s%s", text^, input_str)
			// NOTE(manu): do we really need to clone??? just cast please
		}

		if rl.IsMouseButtonPressed(.LEFT) && !mouse_over(rec) { ui.hot = 0; ui.active = 0 }

	case ui.hot == id:
		if mouse_over(rec) && rl.IsMouseButtonPressed(.LEFT) { ui.active = id;  }
		if !mouse_over(rec) do ui.hot = 0
	}
}

// TODO(manu): Memory management


@(private)
mouse_over :: proc(rec: rl.Rectangle) -> bool {
	return rl.CheckCollisionPointRec(rl.GetMousePosition(), rec)
}


