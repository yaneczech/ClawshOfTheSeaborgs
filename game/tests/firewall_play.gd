extends SceneTree
## The actual LAN menu and settings, with the Windows-only button shown for
## layout verification on every platform. No system firewall changes occur.
var app: Node
var bad := 0
var out := OS.get_environment("DIR")

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")

func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1

func wait(seconds: float) -> void: await create_timer(seconds, true, false, true).timeout

func shot(name: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	app = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	await wait(0.7)
	app.scene.net.emit()
	await app.swapped
	await wait(0.5)
	var page: NetScreen = app.scene
	page.windows_firewall = true
	await wait(0.3)
	expect(page.firewall.visible and not page.firewall.get_global_rect().intersects(page.create.get_global_rect()), "the Windows guide is visible beside hosting controls without overlapping them")
	shot("lan_menu")
	page.firewall.pressed.emit()
	await wait(0.5)
	var guide: Control = app.graphics
	expect(guide != null and app.scene == page and app.link == null, "opening the guide leaves the LAN menu and connection intact")
	guide.automatic = true  # show the released Windows layout without actually elevating
	await wait(0.3)
	shot("firewall_guide")
	expect(not guide.manual.get_global_rect().intersects(guide.advanced.get_global_rect()) and not guide.advanced.get_global_rect().intersects(guide.copy.get_global_rect()), "manual, advanced and copy controls are separate")
	guide.press(KEY_ENTER)
	await wait(0.2)
	expect(app.link == null and app.graphics == guide and guide.message == Words.NET.firewall_unavailable, "an unavailable automatic action gives guidance and does not activate the game behind it")
	shot("firewall_unavailable")
	app.close_graphics()
	Words.talk("en")
	page.firewall.pressed.emit()
	await wait(0.3)
	app.graphics.automatic = true
	await wait(0.3)
	shot("firewall_guide_en")
	app.close_graphics()
	Words.talk("cs")
	await wait(0.3)
	expect(app.scene == page and app.graphics == null, "back returns to the same LAN menu")
	page.create.pressed.emit()
	await wait(0.6)
	expect(app.link != null and app.link.hosting, "hosting can start after consulting the guide")
	# Show the longest normal list of addresses to exercise spacing.
	page.addresses = [["192.168.10.3", "home"], ["10.0.0.1", "home"], ["100.64.10.3", "tailscale"], ["25.12.45.67", "hamachi"]]
	await wait(0.3)
	expect(page.firewall.visible and not page.firewall.get_global_rect().intersects(page.rows[3].get_global_rect()), "host lobby guide remains separate from the fourth address")
	expect(page.firewall.position.y >= page.half(0).end.y and not page.firewall.get_global_rect().intersects(page.leave.get_global_rect()), "host firewall button is outside the panel beside Back, clear of the help text")
	shot("lan_host")
	var link: Link = app.link
	page.firewall.pressed.emit()
	await wait(0.3)
	app.close_graphics()
	expect(app.link == link and link.hosting, "consulting the guide while hosting preserves the listening server")
	app.leave_friends()
	await app.swapped
	await wait(0.6)
	app.show_pause(true)
	await wait(0.3)
	app.overlay.show_tab("pad")
	await wait(0.4)
	expect(app.overlay.switches.team_lights.visible and app.settings.team_lights, "the team light preference is available and enabled by default")
	shot("gamepad_settings")
	app.overlay.switches.team_lights.pressed.emit()
	expect(not Pad.team_lights and not app.settings.team_lights and not Store.read(app.SETTINGS).team_lights, "disabling team lights is persisted")
	print("FIREWALL PLAY ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(bad)
