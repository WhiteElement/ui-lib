package main

import "core:fmt"
import rl "vendor:raylib"
import "ui"

main :: proc() {
	rl.InitWindow(900, 600, "Manu proggt")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	ui_context := ui.Context{}
	toggle_enabled := false
	checkbox_enabled := false
	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		defer rl.EndDrawing()


		if ui.button(&ui_context, 1, {100, 100}, "Manu ist am proggen") {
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
		rl.ClearBackground(rl.LIGHTGRAY)
	}
} 


