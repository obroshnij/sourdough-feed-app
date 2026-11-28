extends TestCase
## Phase 4 project settings, read the way the engine reads them (ProjectSettings):
## - AC-22.12 (audio-direction §8, D-056): the iOS audio session is Ambient, so the ring/silent switch mutes the
##   game, and mix_with_others is on, so the player's own music keeps playing.
## - D-066 (OD-43): imports run single-threaded, out of Godot 4.7.2's first-batch worker race.
## - AC-23.4 (PERF-10, ADR-011, D-065): the screen may sleep, render scale 0.75, MSAA 2x.


func test_ac_22_12_ios_audio_session_is_ambient_and_mixes() -> void:
	var category: int = ProjectSettings.get_setting("audio/general/ios/session_category", -1)
	var names: String = ""
	for p: Dictionary in ProjectSettings.get_property_list():
		if String(p["name"]) == "audio/general/ios/session_category":
			names = String(p.get("hint_string", ""))
	check_eq(names.split(",")[0] if not names.is_empty() else "", "Ambient", "category 0 is Ambient in 4.7.2")
	check_eq(category, 0, "the session category is Ambient")
	check_eq(ProjectSettings.get_setting("audio/general/ios/mix_with_others", false), true, "mix_with_others is on")


func test_d_066_imports_are_single_threaded() -> void:
	check_eq(ProjectSettings.get_setting("editor/import/use_multiple_threads", true), false,
		"editor/import/use_multiple_threads is false (D-066)")


func test_ac_23_4_battery_and_render_settings() -> void:
	check_eq(ProjectSettings.get_setting("display/window/energy_saving/keep_screen_on", true), false, "keep_screen_on off")
	check_eq(float(ProjectSettings.get_setting("rendering/scaling_3d/scale", 1.0)), 0.75, "render scale 0.75")
	check_eq(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)), 1, "MSAA 2x")
	check_eq(OS.is_in_low_processor_usage_mode(), false, "low-processor mode off (D-065)")
