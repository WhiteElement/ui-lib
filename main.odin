package main

import "core:fmt"
import rl "vendor:raylib"
import "ui"

main :: proc() {
	rl.InitWindow(900, 900, "Manu proggt")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	ui.init_font("assets/Inter_18pt-Medium.ttf")
	rl.SetTextureFilter(ui.FONT.texture, rl.TextureFilter.BILINEAR)

	ui_context := ui.Context{}
	toggle_enabled := false
	checkbox_enabled := false
	towns :=[4]string{"Hamburg", "Berlin", "Singen", "Bohlingen"}
	input_text, input_text2, input_text3 : string
	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		defer rl.EndDrawing()

		if rl.IsKeyPressed(.TAB) {
			if rl.IsKeyDown(.LEFT_SHIFT) || rl.IsKeyDown(.RIGHT_SHIFT) {
				ui_context.hot -= 1
				ui_context.active -= 1
			} else {
				if ui_context.active >= 0 {
					ui_context.hot += 1
					ui_context.active += 1
				}
			}
		}

		if ui.button(&ui_context, 1, {100, 100}, "Manu ist am proggen", ui.Button_Config{text = {0, 0, 255, 255}, bg = {255, 0, 0, 255}}) {
			fmt.println("proggen")
		}

		if ui.button(&ui_context, 2, {300, 100}, "Test") {
			fmt.println("Test")
		}

		if ui.button(&ui_context, 3, {500, 100}, "Ok") {
			fmt.println("Ok")
		}

		ui.label({ 100, 200 }, "Test Label")
		ui.label({ 100, 250 }, "Test Label with padding", true)

		if ui.toggle_switch(&ui_context, 4, { 100, 300 }, &toggle_enabled) {
			fmt.println("toggled")
		} 

		if ui.checkbox(&ui_context, 5, { 100, 350 }, "Das ist mein Text", &checkbox_enabled) {
			fmt.println("checked")
		} 

		choice, choice_given := ui.dropdown(&ui_context, 6, { 100, 400 }, towns[:], "Städte").?
		if choice_given {
			fmt.println(choice)
		}

		ui.input(&ui_context, 7, { 100, 500 }, 100, &input_text)
		ui.input(&ui_context, 8, { 100, 550 }, 200, &input_text2)
		ui.input(&ui_context, 9, { 100, 600 }, 250, &input_text3)


		rl.ClearBackground(rl.LIGHTGRAY)
	}
} 


