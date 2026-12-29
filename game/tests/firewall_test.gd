extends SceneTree
## Validate the actual generated Windows commands without altering the host's firewall.
const Firewall := preload("res://game/core/windows_firewall.gd")
var bad := 0
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	var path := "C:/Program Files/Žluťoučký O’Brien's $Game & Co/Clawsh.exe"
	var code := Firewall.rule_script(path, 24816, 24817)
	var path_data := Marshalls.raw_to_base64(path.to_utf8_buffer())
	expect(path_data in code and path not in code, "executable paths are encoded as data, including apostrophes, Unicode and shell metacharacters")
	expect(code.count("-Profile Private") == 4 and code.count("-RemoteAddress LocalSubnet") == 4, "every add or update is scoped to private profile and local subnets")
	expect(code.count("-Direction Inbound") == 4 and code.count("-Action Allow") == 4 and code.count("-EdgeTraversalPolicy Block") == 4, "only inbound access is allowed and edge traversal is blocked")
	expect(code.count("-Program $program") == 4 and code.count("-Protocol TCP -LocalPort 24816") == 2 and code.count("-Protocol UDP -LocalPort 24817") == 2, "both inbound rules target the exact executable and LAN ports")
	expect(code.count("New-NetFirewallRule") == 2 and code.count("Set-NetFirewallRule") == 2 and code.count("Get-NetFirewallRule") == 2, "repeated setup updates only its own named rules")
	expect("-Profile Any" not in code and "-Profile Public" not in code and "Remove-NetFirewallRule" not in code and "Set-NetFirewallProfile" not in code, "no global firewall or unrelated rule changes")
	expect(code == Firewall.rule_script(path, 24816, 24817) and code != Firewall.rule_script("C:/Other/Clawsh.exe", 24816, 24817), "rule names are stable per installation rather than shared by all installations")
	var parent := Firewall.launch_script("C:/Windows/System32/WindowsPowerShell/v1.0/powershell.exe", code)
	expect("-Verb RunAs -Wait -PassThru" in parent and "exit $p.ExitCode" in parent and "1223" in parent, "UAC confirmation and the elevated child's real result are propagated")
	expect(Firewall.encoded(code) in parent and Marshalls.base64_to_raw(Firewall.encoded(code)).get_string_from_utf16() == code, "PowerShell receives UTF-16 encoded commands without shell interpolation")
	Firewall.start()
	expect(Firewall.pid < 0 and Firewall.status == "unavailable", "tests never launch an elevated process")
	print("FIREWALL ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(bad)
