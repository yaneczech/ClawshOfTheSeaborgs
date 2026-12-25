extends SceneTree
## The picture of the application: a claw with the lost nut between its teeth.
## Few large shapes, so that it can be told even at 16 points.
## Godot --headless --path . -s res://game/source/build_app_icon.gd      (writes assets/app_icon.png and docs/web/ikona.png)
const Logo := preload("res://game/source/build_logo.gd")
const PLATE := 'x="100" y="100" width="824" height="824" rx="186"'
const CLAW := "M 392 858 C 236 790 168 640 190 478 C 212 312 336 190 520 146 C 452 236 420 312 428 388 L 486 392 L 456 452 L 522 466 L 506 528 L 566 532 L 594 474 L 636 498 C 700 440 736 366 744 262 C 860 408 858 626 742 752 C 690 808 640 842 600 862 Z"
const TIPS := ["M 520 146 C 410 170 320 226 262 304 C 320 330 376 336 424 340 C 434 272 466 212 520 146 Z", "M 744 262 C 806 344 834 446 824 546 C 776 520 736 484 700 424 C 728 376 740 324 744 262 Z"]
const SHADE := "M 150 600 C 300 780 640 790 880 520 L 900 900 L 150 900 Z"
const GLINT := "M 246 560 C 240 500 250 440 276 390"
const SEAM := "M 566 532 C 548 600 560 690 640 850"
const NUT := Vector2(588, 318)
const SIDE := Vector2(24, 28)        # how far it stands out, as in the logo

func _initialize() -> void:
	var ink := "#" + Logo.INK
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>'
	svg += '<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6a35e0"/><stop offset="1" stop-color="#2b1466"/></linearGradient>'
	svg += '<clipPath id="in"><rect %s/></clipPath></defs>' % PLATE
	svg += '<rect %s fill="url(#sea)"/>' % PLATE
	# Rays from the bite.
	var rays := ""
	var heart := NUT
	for i in 12:
		var a := heart + Vector2.from_angle(i * TAU / 12) * 1100
		var b := heart + Vector2.from_angle((i + 0.5) * TAU / 12) * 1100
		rays += "M%s %sL%.1f %.1fL%.1f %.1fZ" % [heart.x, heart.y, a.x, a.y, b.x, b.y]
	svg += '<g clip-path="url(#in)"><path d="%s" fill="#ff3fb0" fill-opacity="0.30"/></g>' % rays
	svg += '<g clip-path="url(#in)">'
	# The wrist comes from below.
	svg += '<path d="M 420 840 L 400 1000 L 640 1000 L 590 840 Z" fill="#4b4a94" stroke="%s" stroke-width="30"/><path d="M 400 912 L 620 912" stroke="%s" stroke-width="22"/></g>' % [ink, ink]
	svg += '<g transform="rotate(7 512 512) translate(512 512) scale(0.93) translate(-516 -508)">'
	svg += claw(ink, ink, 58, SIDE)
	for i in range(12, 0, -1): svg += claw("#8a1a3a", "#8a1a3a", 6, SIDE * i / 12.0)
	svg += claw(ink, ink, 58, Vector2.ZERO)
	svg += claw("#ff8a1f", ink, 0, Vector2.ZERO)
	svg += '<clipPath id="c"><path d="%s"/></clipPath><g clip-path="url(#c)"><path d="%s" fill="#e8551a"/>' % [CLAW, SHADE]
	for tip in TIPS: svg += '<path d="%s" fill="#%s"/>' % [tip, Logo.HOT]
	svg += '<path d="%s" fill="none" stroke="%s" stroke-width="18"/></g>' % [SEAM, ink]
	svg += '<path d="%s" fill="none" stroke="#ffe2b0" stroke-width="30" stroke-linecap="round"/>' % GLINT
	svg += '<path d="%s" fill="none" stroke="%s" stroke-width="20" stroke-linejoin="round"/>' % [CLAW, ink]
	# The screw of its joint.
	svg += '<circle cx="500" cy="676" r="60" fill="%s"/><circle cx="500" cy="676" r="43" fill="#ffd23f"/><path d="M 474 706 L 526 646" stroke="%s" stroke-width="16"/>' % [ink, ink]
	# The nut it has caught.
	var d := "M"
	for i in 6:
		var p := NUT + Vector2.from_angle(i * TAU / 6 + 0.35) * 92
		d += "%.1f %.1f%s" % [p.x, p.y, "L" if i < 5 else "Z"]
	svg += '<path d="%s" fill="%s" stroke="%s" stroke-width="56" stroke-linejoin="round"/><path d="%s" fill="#7ff5ea" stroke="#7ff5ea" stroke-width="14" stroke-linejoin="round"/>' % [d, ink, ink, d]
	svg += '<circle cx="%d" cy="%d" r="42" fill="%s"/></g>' % [NUT.x, NUT.y, ink]
	svg += '<rect x="107" y="107" width="810" height="810" rx="180" fill="none" stroke="#2ff2dc" stroke-width="14"/></svg>'
	var picture := Image.new()
	picture.load_svg_from_string(svg, 2.0)
	picture.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	picture.save_png("res://game/assets/app_icon.png")
	picture.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	picture.save_png("res://docs/web/ikona.png")
	quit()

func claw(fill: String, edge: String, thick: float, move: Vector2) -> String:
	return '<g transform="translate(%.1f %.1f)"><path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/></g>' % [move.x, move.y, CLAW, fill, edge, thick]
