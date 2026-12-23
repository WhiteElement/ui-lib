package main

import "core:fmt"
import "core:mem"
import "core:strings"
import rl "vendor:raylib"
import "ui"

LOG_VIEW_HEIGHT: f32 : 500

log_bottom_offset :: proc(lines: []string) -> f32 {
	return max(0, f32(len(lines)) * ui.text_view_line_height() - LOG_VIEW_HEIGHT)
}


main :: proc() {
	rl.InitWindow(900, 900, "Manu proggt")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	ui.init_font("assets/Inter_18pt-Medium.ttf", 18)
	rl.SetTextureFilter(ui.FONT.texture, rl.TextureFilter.BILINEAR)

	frame_arena: mem.Arena
	frame_buf := make([]u8, 1 * mem.Megabyte)
	mem.arena_init(&frame_arena, frame_buf)
	frame_alloc := mem.arena_allocator(&frame_arena)

	ui_context := ui.Context{ frame_allocator = frame_alloc }
	ui.set_tablist(&ui_context, []int{1, 2, 3, 4, 5, 6, 9, 8, 7, 10, 11, 12, 13})
	toggle_enabled := false
	checkbox_enabled := false
	towns :=[4]string{"Hamburg", "Berlin", "Singen", "Bohlingen"}
	town : Maybe(int) = nil

	log_lines: [dynamic]string
	defer delete(log_lines)
	for i in 0..<60 {
		if i == 17 {
			append(&log_lines, "VERY LONG LOG LINE: this line is intentionally much wider than the view so horizontal clipping can be tested visually 0123456789")
		} else {
			append(&log_lines, fmt.tprintf("[%02d] example log message %d", i+1, i*42))
		}
	}
	log_scroll: ui.Scroll_State

	input_text_builder, _ := strings.builder_make_none()
	input_text2_builder, _ := strings.builder_make_none() 
	input_text3_builder, _ := strings.builder_make_none()
	defer strings.builder_destroy(&input_text_builder)
	defer strings.builder_destroy(&input_text2_builder)
	defer strings.builder_destroy(&input_text3_builder)
	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		defer rl.EndDrawing()
		defer mem.free_all(ui_context.frame_allocator)
		rl.ClearBackground(rl.LIGHTGRAY)

		ui.begin_frame(&ui_context)

		if ui.button(&ui_context, 1, {100, 100}, "Manu ist am proggen", ui.Button_Config{text = {0, 0, 255, 255}, bg = {255, 0, 0, 255}}) {
			fmt.println("proggen")
		}

		if ui.button(&ui_context, 2, {300, 100}, "Test") {
			fmt.println("Test")
		}

		if ui.button(&ui_context, 3, {500, 100}, "Ok") {
			fmt.println("Ok")
		}

		ui.label(&ui_context, { 100, 200 }, "Test Label")
		ui.label(&ui_context, { 100, 250 }, "Test Label with padding", true)

		if ui.toggle_switch(&ui_context, 4, { 100, 300 }, &toggle_enabled) {
			fmt.println("toggled")
		} 

		if ui.checkbox(&ui_context, 5, { 100, 350 }, "Das ist mein Text", &checkbox_enabled) {
			fmt.println("checked")
		} 


		ui.input(&ui_context, 7, { 100, 500 }, 100, &input_text_builder)
		ui.input(&ui_context, 8, { 100, 550 }, 200, &input_text2_builder)
		ui.input(&ui_context, 9, { 100, 600 }, 250, &input_text3_builder)

		if ui.dropdown(&ui_context, 6, { 400, 400 }, towns[:], "Städte", &town) {
			fmt.println(town)
		}

		ui.text_view(&ui_context, 10, { 650, 100 }, 230, LOG_VIEW_HEIGHT, log_lines[:], &log_scroll)

		if ui.button(&ui_context, 11, { 650, 620 }, "Add Log Line") {
			follow_tail := log_scroll.offset >= log_bottom_offset(log_lines[:]) - 2
			append(&log_lines, fmt.tprintf("[%02d] new log entry at %.2fs", len(log_lines)+1, rl.GetTime()))
			if follow_tail {
				log_scroll.offset = log_bottom_offset(log_lines[:])
			}
		}
		if ui.button(&ui_context, 12, { 650, 670 }, "Scroll to Top") {
			log_scroll.offset = 0
		}
		if ui.button(&ui_context, 13, { 650, 720 }, "Scroll to Bottom") {
			log_scroll.offset = log_bottom_offset(log_lines[:])
		}

	}
} 


