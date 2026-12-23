
/*
 * How to use:
 * - create a context with an arena		ui.Context{ frame_allocator = alloc }
 * - init the font and size 			ui.init_font()
 * - optional: set a tablist 			ui.set_tablist()
 * - begin_frame each iter 				ui.begin_frame()
 * - free arena on each frame 			defer mem.free_all(ui_context.frame_allocator)
*/
package ui

import rl "vendor:raylib"
import "core:strings"
import "core:fmt"
import "core:mem"
import "core:unicode/utf8"

FONT_SIZE: f32
FONT: rl.Font

BUTTON_PAD: f32 : 10
LABEL_PAD: f32 : 10

INPUT_PAD_X: f32 : 5
INPUT_PAD_Y: f32 : 5
INPUT_CURSOR_THICKNESS: f32 : 1
INPUT_CURSOR_GAP: f32 : 2

TOGGLE_PAD: f32 : 3
TOGGLE_WIDTH: f32 : 60
TOGGLE_HEIGHT: f32 : 30

CHECKBOX_PAD: f32 : 3
CHECKBOX_SIZE: f32 : 15

DROPDOWN_PAD_X: f32 : 10
DROPDOWN_PAD_Y: f32 : 10
DROPDOWN_PAD_RIGHT: f32 : 60
DROPDOWN_ITEM_PAD_X: f32 : 5
DROPDOWN_ITEM_GAP: f32 : 3
DROPDOWN_ITEM_TOP_GAP: f32 : 5
DROPDOWN_ARROW_LINE_THICKNESS: f32 : 1.5

Context :: struct {
	// This arena needs to be provided and cleared every frame
	frame_allocator: mem.Allocator,
	hot: int,
	active: int,

	// Optional tab order; set once with set_tablist.
	tablist: []int,
}

Button_Config :: struct {
	bg		: rl.Color,
	active	: rl.Color,
	hover	: rl.Color,
	text	: rl.Color
}

// TODOS
// - Mem Management: 1 Arena (der String Pointer von Input muss durch einen strings.Builder ersetzt werden)
// - Configs für alles
// - File Picker
// - Dialog
// - Toast

init_font :: proc(path: cstring, font_size: f32) {
	codepoints := make([]rune, 224)
	for i in 0..<224 {
		codepoints[i] = rune(i+32)
	}
	defer delete(codepoints)

	FONT = rl.LoadFontEx(path, i32(font_size), raw_data(codepoints), i32(len(codepoints)))
	FONT_SIZE = font_size
}

set_tablist :: proc(ui: ^Context, ids: []int) {
	ui.tablist = ids
}

begin_frame :: proc(ui: ^Context) {
	ui.hot = 0
	rl.SetMouseCursor(.DEFAULT)
	if len(ui.tablist) == 0 || !rl.IsKeyPressed(.TAB) do return

	back := rl.IsKeyDown(.LEFT_SHIFT) || rl.IsKeyDown(.RIGHT_SHIFT)
	step := -1 if back else 1

	idx := -1
	for id, i in ui.tablist {
		if id == ui.active {
			idx = i
			break
		}
	}

	if idx == -1 {
		ui.active = ui.tablist[len(ui.tablist) - 1] if back else ui.tablist[0]
		return
	}

	next := idx + step
	if next < 0 do next = len(ui.tablist) - 1
	if next >= len(ui.tablist) do next = 0
	ui.active = ui.tablist[next]
}

button :: proc(ui: ^Context, id: int, pos: rl.Vector2, text: string, config := Button_Config{}) -> bool {
	text_col := config.text if config.text != {} else rl.WHITE
	hover_col := config.hover if config.hover != {} else rl.BLUE
	active_col := config.active if config.active != {} else rl.SKYBLUE
	bg_col := config.bg if config.bg != {} else rl.DARKBLUE
	text_c := strings.clone_to_cstring(text, ui.frame_allocator)
	measure := rl.MeasureTextEx(FONT, text_c, FONT_SIZE, 1.0)
	width : f32 = measure.x + 2 * BUTTON_PAD
	height : f32 = measure.y + 2 * BUTTON_PAD
	rec := rl.Rectangle{ pos.x, pos.y, width, height }
	
	switch {
	case ui.active == id:
		rl.DrawRectangleRec(rec, active_col)
	case ui.hot == id: 
		rl.DrawRectangleRec(rec, hover_col)
	case:
		rl.DrawRectangleRec(rec, bg_col)

	}
	rl.DrawTextEx(FONT, text_c, rl.Vector2{pos.x + BUTTON_PAD, pos.y + BUTTON_PAD}, FONT_SIZE, 1.0, text_col)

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

label :: proc(ui: ^Context, pos: rl.Vector2, text: string, add_padding := false) {
	text_c := strings.clone_to_cstring(text, ui.frame_allocator)

	if add_padding {
		rl.DrawTextEx(FONT, text_c, rl.Vector2{pos.x + LABEL_PAD, pos.y + LABEL_PAD}, FONT_SIZE, 1.0, rl.BLACK)
	} else {
		rl.DrawTextEx(FONT, text_c, rl.Vector2{pos.x, pos.y}, FONT_SIZE, 1.0, rl.BLACK)
	}
}

toggle_switch :: proc(ui: ^Context, id: int, pos: rl.Vector2, enabled: ^bool) -> bool {
	width, height :f32= TOGGLE_WIDTH, TOGGLE_HEIGHT
	main := rl.Rectangle{ pos.x, pos.y, width, height }
	rl.DrawRectangleRec(main, rl.GRAY)

	switchy_x := enabled^ ? pos.x + TOGGLE_PAD + (width/2) : pos.x + TOGGLE_PAD
	switchy := rl.Rectangle{ switchy_x , pos.y + TOGGLE_PAD, (width / 2) - 2 * TOGGLE_PAD, height - (2 * TOGGLE_PAD)}
	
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
	width :f32= CHECKBOX_SIZE
	main := rl.Rectangle{ pos.x, pos.y, width, width }
	
	rl.DrawRectangleLines(i32(pos.x), i32(pos.y), i32(width), i32(width), rl.BLACK)

	if enabled^ {
		rl.DrawRectangleRec({pos.x + CHECKBOX_PAD, pos.y + CHECKBOX_PAD, width - 2*CHECKBOX_PAD, width - 2*CHECKBOX_PAD}, rl.BLACK)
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
		text_c := strings.clone_to_cstring(opt, ui.frame_allocator)
		len := rl.MeasureTextEx(FONT, text_c, FONT_SIZE, 1.0)
		if len.x > longest.x do longest = len
	}

	width := DROPDOWN_PAD_X + longest.x + DROPDOWN_PAD_RIGHT
	height := 2*DROPDOWN_PAD_Y + longest.y
	rl.DrawRectangleLines(i32(pos.x), i32(pos.y), i32(width), i32(height), rl.BLACK)
	c, ok := choice.?
	label(ui, { pos.x + DROPDOWN_PAD_X, pos.y + DROPDOWN_PAD_Y }, options[c] if ok else placeholder, false)


	if mouse_over({pos.x, pos.y, width, height}) && rl.IsMouseButtonPressed(.LEFT) {
		ui.active = ui.active == id ? 0 : id
	}

	{
		length := height/4
		mid := rl.Vector2{pos.x + width - (DROPDOWN_PAD_RIGHT/2), pos.y + (height/2) + (length/2)}
		left := rl.Vector2{mid.x - (length), mid.y - length}
		right := rl.Vector2{mid.x + (length), mid.y - length}
		rl.DrawLineEx(left, mid, DROPDOWN_ARROW_LINE_THICKNESS, rl.BLACK)
		rl.DrawLineEx(right, mid, DROPDOWN_ARROW_LINE_THICKNESS, rl.BLACK)
	}

	if ui.active == id {
		offset := pos.y + height
		for opt, idx in options {
			item_height := longest.y + DROPDOWN_ITEM_GAP
			rec := rl.Rectangle{pos.x, offset, width, item_height}
			rl.DrawRectangleRec(rec, rl.ORANGE if mouse_over(rec) else rl.RED)
			label(ui, {pos.x + DROPDOWN_ITEM_PAD_X, offset}, opt)
			offset = offset + item_height

			if rl.IsMouseButtonPressed(.LEFT) && mouse_over(rec) { 
				ui.active = 0
				choice^ = idx
				return true 
			}
		}
	}

	return false
}

input :: proc(ui: ^Context, id: int, pos: rl.Vector2, width: f32, text_builder: ^strings.Builder) {
	// DRAW
	big_char :cstring = "Ä"
	height := rl.MeasureTextEx(FONT, big_char, FONT_SIZE, 1.0).y + 2 * INPUT_PAD_Y

	text_c := strings.clone_to_cstring(strings.to_string(text_builder^), ui.frame_allocator)
	text_len_measure := rl.MeasureTextEx(FONT, text_c, FONT_SIZE, 1.0)
	max_input_width := width - 2*INPUT_PAD_X
	start_idx := 1
	for text_len_measure.x > max_input_width {
		substr, ok := strings.substring_from(strings.to_string(text_builder^), start_idx)
		if !ok do fmt.println("Could not substring from", start_idx)
		text_c = strings.clone_to_cstring(substr, ui.frame_allocator)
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
				pos.x + INPUT_PAD_X + text_len_measure.x + INPUT_CURSOR_GAP,
				pos.y + INPUT_PAD_Y, 
				INPUT_CURSOR_THICKNESS, 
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
		if rl.IsKeyPressed(.BACKSPACE) || rl.IsKeyPressedRepeat(.BACKSPACE) {
			str := strings.to_string(text_builder^)
			substr, ok := strings.substring_to(str, utf8.rune_count(str) - 1)
			if ok {
				strings.builder_reset(text_builder)
				strings.write_string(text_builder, substr)
			}
		}
		

		input: rune = 0 
		for {
			input = rl.GetCharPressed()
			if input != 0 {
				strings.write_rune(text_builder, input)
			} else { break }
		}

		if rl.IsMouseButtonPressed(.LEFT) && !mouse_over(rec) { ui.hot = 0; ui.active = 0 }

	case ui.hot == id:
		if mouse_over(rec) && rl.IsMouseButtonPressed(.LEFT) { ui.active = id;  }
		if !mouse_over(rec) do ui.hot = 0
	}
}

@(private)
mouse_over :: proc(rec: rl.Rectangle) -> bool {
	return rl.CheckCollisionPointRec(rl.GetMousePosition(), rec)
}
