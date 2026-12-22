extends SceneTree
## Runner self-test: Godot 4.7.2 can print part of its exit report on stdout after RESULT (seen on 2026-12-19:
## "ERROR: 39 RID allocations of type ... were leaked at exit."). run.sh must still find RESULT and leave the
## leak to its leak guard, instead of failing with "no RESULT line".


func _initialize() -> void:
	print("PASS res://tests/test_fake.gd::test_fake (1 checks)")
	print("RESULT: 1 passed, 0 failed, 0 skipped")
	print("ERROR: 39 RID allocations of type 'PN13RendererDummy14TextureStorage12DummyTextureE' were leaked at exit.")
	print("   at: finalize (servers/rendering/dummy/storage/texture_storage.cpp:40)")
	quit(0)
