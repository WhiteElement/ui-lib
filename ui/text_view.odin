
/*
 * Read-only multiline text view (log viewer) with vertical scrollbar.
 * - lines: one []string entry per line; caller can append/replace it each frame
 * - state: caller-owned Scroll_State; set state.offset to jump anywhere
 * - returns true when the user scrolled this frame (wheel / drag / track click)
 * - uses ids id (content area) and id + 1 (scrollbar)
 */
package ui

import "core:strings"
import rl "vendor:raylib"

TEXT_VIEW_PAD_X: f32 : 5
TEXT_VIEW_PAD_Y: f32 : 2
TEXT_VIEW_WHEEL_LINES: f32 : 3

TEXT_VIEW_BG_COLOR: rl.Color : {255, 255, 255, 255}
TEXT_VIEW_BORDER_COLOR: rl.Color : {0, 0, 0, 255}
TEXT_VIEW_TEXT_COLOR: rl.Color : {0, 0, 0, 255}

Text_View_Config :: struct {
	bg: rl.Color,
	border: rl.Color,
	text: rl.Color,
	// Set to > 0 to override the font-derived line height.
	line_height: f32,
	scrollbar: Scrollbar_Config,
}

text_view_line_height :: proc(config := Text_View_Config{}) -> f32 {
	if config.line_height > 0 do return config.line_height
	big_char : cstring = "Ä"
	return rl.MeasureTextEx(FONT, big_char, FONT_SIZE, 1.0).y + 2 * TEXT_VIEW_PAD_Y
}

text_view :: proc(ui: ^Context, id: int, pos: rl.Vector2, width: f32, height: f32, lines: []string, state: ^Scroll_State, config := Text_View_Config{}) -> bool {
	bg_col := config.bg if config.bg != {} else TEXT_VIEW_BG_COLOR
	border_col := config.border if config.border != {} else TEXT_VIEW_BORDER_COLOR
	text_col := config.text if config.text != {} else TEXT_VIEW_TEXT_COLOR

	whole := rl.Rectangle{pos.x, pos.y, max(0, width), max(0, height)}
	content_width := max(0, whole.width - SCROLLBAR_WIDTH)
	content_rec := rl.Rectangle{whole.x, whole.y, content_width, whole.height}
	scrollbar_rec := rl.Rectangle{whole.x + content_width, whole.y, SCROLLBAR_WIDTH, whole.height}

	rl.DrawRectangleRec(whole, bg_col)
	rl.DrawRectangleLines(i32(whole.x), i32(whole.y), i32(whole.width), i32(whole.height), border_col)

	line_height := text_view_line_height(config)
	content_height := f32(len(lines)) * line_height
	clamp_scroll(state, content_height, content_rec.height)
	offset_before_input := state.offset

	// Mouse wheel over the whole view; positive wheel scrolls up (decreases offset).
	if mouse_over(whole) {
		wheel := rl.GetMouseWheelMove()
		if wheel != 0 {
			state.offset -= wheel * line_height * TEXT_VIEW_WHEEL_LINES
			clamp_scroll(state, content_height, content_rec.height)
		}
	}
	if mouse_over(content_rec) do ui.hot = id

	// Scissor clips long lines horizontally and partial lines at the top/bottom.
	if content_rec.width > 0 && content_rec.height > 0 {
		rl.BeginScissorMode(i32(content_rec.x), i32(content_rec.y), i32(content_rec.width), i32(content_rec.height))
		if line_height > 0 {
			first := max(0, int(state.offset / line_height))
			visible := int(content_rec.height / line_height) + 2
			last := min(len(lines), first + visible)
			sub_offset := state.offset - f32(first) * line_height
			for i in first..<last {
				if lines[i] == "" do continue
				text_c := strings.clone_to_cstring(lines[i], ui.frame_allocator)
				y := content_rec.y - sub_offset + TEXT_VIEW_PAD_Y + f32(i - first) * line_height
				rl.DrawTextEx(FONT, text_c, rl.Vector2{content_rec.x + TEXT_VIEW_PAD_X, y}, FONT_SIZE, 1.0, text_col)
			}
		}
		rl.EndScissorMode()
	}

	scrollbar(ui, id + 1, scrollbar_rec, content_height, state, config.scrollbar)

	return state.offset != offset_before_input
}
