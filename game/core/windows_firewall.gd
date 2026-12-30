extends RefCounted
## An explicit, user-initiated Windows firewall operation. Both rules are
## confined to this executable, the private profile, local subnets and LAN ports.
static var pid := -1
static var status := ""

static func available() -> bool: return OS.get_name() == "Windows"

static func executable() -> String: return OS.get_executable_path()

static func automatic_available() -> bool:
	return available() and not OS.has_feature("editor") and not OS.has_environment("SEABORGS_TEST") and FileAccess.file_exists(executable()) and FileAccess.file_exists(powershell())

static func powershell() -> String:
	return OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")

static func quote(value: String) -> String: return "'" + value.replace("'", "''") + "'"

static func encoded(script: String) -> String: return Marshalls.raw_to_base64(script.to_utf16_buffer())

## Decode paths as data inside PowerShell, including quotes and non-ASCII names.
static func path_expression(path: String) -> String:
	return "[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('%s'))" % Marshalls.raw_to_base64(path.to_utf8_buffer())

## An individual rule name per executable and port, so retries update our own
## entries without changing the user's existing firewall settings or other copies.
static func rule_script(path: String, tcp: int, udp: int) -> String:
	var name := "Clawsh-LAN-" + path.to_lower().sha256_text().left(20)
	var script := "$ErrorActionPreference = 'Stop'\ntry {\n"
	script += "Import-Module (Join-Path $PSHOME 'Modules/NetSecurity/NetSecurity.psd1') -ErrorAction Stop\n$program = [IO.Path]::GetFullPath(%s)\n" % path_expression(path)
	for rule in [["TCP", tcp], ["UDP", udp]]:
		var label := "%s-%s-%d" % [name, rule[0], rule[1]]
		var display := "Clawsh of the Seaborgs - LAN %s %d" % [rule[0], rule[1]]
		var scope := "-PolicyStore PersistentStore -Name %s -Direction Inbound -Action Allow -Enabled True -Profile Private -RemoteAddress LocalSubnet -EdgeTraversalPolicy Block -Program $program -Protocol %s -LocalPort %d" % [quote(label), rule[0], rule[1]]
		script += "if (Get-NetFirewallRule -PolicyStore PersistentStore -Name %s -ErrorAction SilentlyContinue) {\n" % quote(label)
		script += "Set-NetFirewallRule %s -ErrorAction Stop | Out-Null\n" % scope
		script += "} else {\nNew-NetFirewallRule %s -DisplayName %s -ErrorAction Stop | Out-Null\n}\n" % [scope, quote(display)]
	script += "exit 0\n} catch { exit 1 }\n"
	return script

## The parent waits for the elevated child and reports its real exit status.
## The only way to elevate is the Windows UAC confirmation.
static func launch_script(power: String, rules: String) -> String:
	return "$ErrorActionPreference = 'Stop'\ntry {\n$power = [IO.Path]::GetFullPath(%s)\n$p = Start-Process -FilePath $power -ArgumentList @('-NoLogo','-NoProfile','-NonInteractive','-EncodedCommand','%s') -Verb RunAs -Wait -PassThru\nexit $p.ExitCode\n} catch {\nif ($_.Exception.NativeErrorCode -eq 1223) { exit 2 }\nexit 1\n}\n" % [path_expression(power), encoded(rules)]

static func start() -> void:
	poll()
	if pid > 0: return
	if not automatic_available():
		status = "unavailable"
		return
	if Link.PORT < 1 or Link.PORT > 65535:
		status = "failed"
		return
	var script := launch_script(powershell(), rule_script(executable(), Link.PORT, Link.CALL))
	pid = OS.create_process(powershell(), ["-NoLogo", "-NoProfile", "-NonInteractive", "-EncodedCommand", encoded(script)])
	status = "working" if pid > 0 else "failed"

static func poll() -> void:
	if pid <= 0 or OS.is_process_running(pid): return
	var code := OS.get_process_exit_code(pid)
	pid = -1
	status = "success" if code == 0 else ("cancelled" if code == 2 else "failed")

static func open_manual() -> bool:
	if not available(): return false
	var control := OS.get_environment("SystemRoot").path_join("System32/control.exe")
	if FileAccess.file_exists(control) and OS.create_process(control, ["/name", "Microsoft.WindowsFirewall", "/page", "pageConfigureApps"]) > 0: return true
	return OS.shell_open("ms-settings:windowsdefender") == OK

static func open_advanced() -> bool:
	if not available(): return false
	var system := OS.get_environment("SystemRoot").path_join("System32")
	return OS.create_process(system.path_join("mmc.exe"), [system.path_join("wf.msc")]) > 0
