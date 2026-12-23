
/*
 * Reusable vertical scrollbar with caller-owned scroll state.
 * - create a Scroll_State (offset is a vertical pixel offset) and pass its pointer
 * - the caller may read or write state.offset at any time; widgets clamp it
 * - scrollbar handles thumb dragging and track paging; wheel is handled by the owner
 */
package ui

import rl "vendor:raylib"

SCROLLBAR_WIDTH: f32 : 12
SCROLLBAR_PAD: f32 : 2
SCROLLBAR_MIN_THUMB: f32 : 20

SCROLLBAR_TRACK_COLOR: rl.Color : {40, 40, 45, 255}
SCROLLBAR_THUMB_COLOR: rl.Color : {110, 110, 120, 255}
SCROLLBAR_THUMB_HOVER_COLOR: rl.Color : {150, 150, 160, 255}
SCROLLBAR_THUMB_ACTIVE_COLOR: rl.Color : {180, 180, 195, 255}

Scroll_State :: struct {
	// Vertical scroll offset in pixels. Owned by the caller and freely mutable.
	offset: f32,
	// Private: mouse Y relative to thumb top while dragging.
	drag_grab: f32,
}

Scrollbar_Config :: struct {
	track: rl.Color,
	thumb: rl.Color,
	thumb_hover: rl.Color,
	thumb_active: rl.Color,
}

@(private)
max_scroll :: proc(content_height, viewport_height: f32) -> f32 {
	return max(0, content_height - viewport_height)
}

@(private)
clamp_scroll :: proc(state: ^Scroll_State, content_height, viewport_height: f32) {
	state.offset = clamp(state.offset, 0, max_scroll(content_height, viewport_height))
}

@(private)
scrollbar_metrics :: proc(rec: rl.Rectangle, content_height: f32, offset: f32) -> (thumb: rl.Rectangle, max_offset: f32) {
	max_offset = max_scroll(content_height, rec.height)
	track_height := max(0, rec.height - 2 * SCROLLBAR_PAD)
	if max_offset <= 0 || content_height <= 0 || track_height <= 0 {
		thumb = {rec.x + SCROLLBAR_PAD, rec.y + SCROLLBAR_PAD, max(0, rec.width - 2 * SCROLLBAR_PAD), track_height}
		return
	}

	thumb_height := min(track_height, max(SCROLLBAR_MIN_THUMB, rec.height * rec.height / content_height))
	travel := track_height - thumb_height
	thumb = {
		rec.x + SCROLLBAR_PAD,
		rec.y + SCROLLBAR_PAD + (offset / max_offset) * travel,
		max(0, rec.width - 2 * SCROLLBAR_PAD),
		thumb_height,
	}
	return
}

scrollbar :: proc(ui: ^Context, id: int, rec: rl.Rectangle, content_height: f32, state: ^Scroll_State, config := Scrollbar_Config{}) {
	track_col := config.track if config.track != {} else SCROLLBAR_TRACK_COLOR
	thumb_col := config.thumb if config.thumb != {} else SCROLLBAR_THUMB_COLOR
	hover_col := config.thumb_hover if config.thumb_hover != {} else SCROLLBAR_THUMB_HOVER_COLOR
	active_col := config.thumb_active if config.thumb_active != {} else SCROLLBAR_THUMB_ACTIVE_COLOR

	clamp_scroll(state, content_height, rec.height)
	thumb, max_offset := scrollbar_metrics(rec, content_height, state.offset)
	rl.DrawRectangleRec(rec, track_col)

	// No scrollable content: draw an inactive full-height thumb and drop stale drag state.
	if max_offset <= 0 {
		rl.DrawRectangleRec({rec.x + SCROLLBAR_PAD, rec.y + SCROLLBAR_PAD, max(0, rec.width - 2 * SCROLLBAR_PAD), max(0, rec.height - 2 * SCROLLBAR_PAD)}, thumb_col)
		if ui.active == id do ui.active = 0
		return
	}

	dragging := ui.active == id
	over_bar := mouse_over(rec)
	over_thumb := mouse_over(thumb)
	if over_bar do ui.hot = id

	switch {
	case dragging:
		rl.DrawRectangleRec(thumb, active_col)
	case over_thumb:
		rl.DrawRectangleRec(thumb, hover_col)
	case:
		rl.DrawRectangleRec(thumb, thumb_col)
	}

	track_height := max(0, rec.height - 2 * SCROLLBAR_PAD)
	thumb_travel := track_height - thumb.height

	switch {
	case dragging:
		rl.SetMouseCursor(.POINTING_HAND)
		if rl.IsMouseButtonDown(.LEFT) {
			if thumb_travel > 0 {
				new_thumb_y := rl.GetMousePosition().y - state.drag_grab
				state.offset = clamp((new_thumb_y - (rec.y + SCROLLBAR_PAD)) / thumb_travel, 0, 1) * max_offset
				clamp_scroll(state, content_height, rec.height)
			}
		}
		if rl.IsMouseButtonReleased(.LEFT) do ui.active = 0

	case over_thumb:
		rl.SetMouseCursor(.POINTING_HAND)
		if rl.IsMouseButtonPressed(.LEFT) {
			ui.active = id
			state.drag_grab = rl.GetMousePosition().y - thumb.y
		}

	case over_bar:
		if rl.IsMouseButtonPressed(.LEFT) {
			// Page up or down depending on which side of the thumb was clicked.
			click_y := rl.GetMousePosition().y
			state.offset += rec.height if click_y > thumb.y + thumb.height else -rec.height
			clamp_scroll(state, content_height, rec.height)
		}
	}
}
