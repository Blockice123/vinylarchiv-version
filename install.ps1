# Vinylarchiv installieren oder aktualisieren (Windows PowerShell).
# Holt die neueste Version aus dem privaten Repository (GitHub-Anmeldung mit Einladung noetig)
# und startet sie mit Docker. Sammlung und .env bleiben beim Aktualisieren erhalten.
# Anderer Ordner als ~\vinylarchiv: vorher $env:VINYL_DIR setzen.
# Diese Datei bleibt reines ASCII, weil Windows PowerShell 5.1 Umlaute sonst je nach Aufruf falsch liest.

function Install-Vinylarchiv {
	# Programme wie docker schreiben auch Fortschritt nach stderr, darum hier nicht "Stop";
	# Erfolg wird ueber $LASTEXITCODE geprueft, eigene Schritte laufen mit -ErrorAction Stop.
	$ErrorActionPreference = 'Continue'
	$ProgressPreference = 'SilentlyContinue'
	[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
	$ae = [char]0xE4; $oe = [char]0xF6; $ue = [char]0xFC

	$repo = 'Blockice123/vinylarchiv'
	$ziel = if ($env:VINYL_DIR) { $env:VINYL_DIR } else { Join-Path $HOME 'vinylarchiv' }
	$projekt = if ($env:COMPOSE_PROJECT_NAME) { $env:COMPOSE_PROJECT_NAME } else { 'vinylarchiv' }
	$envDatei = Join-Path $ziel '.env'
	$tmp = Join-Path ([IO.Path]::GetTempPath()) ('vinylarchiv-' + [guid]::NewGuid())

	function Sag($text) { Write-Host "`n$text" -ForegroundColor Cyan }
	function Wert($name, $vorgabe) {
		$zeile = Get-Content -LiteralPath $envDatei | Where-Object { $_ -match "^$name=" } | Select-Object -Last 1
		$w = if ($zeile) { ($zeile -replace "^$name=", '').Trim(" `"'") } else { '' }
		if ($w) { $w } else { $vorgabe }
	}

	try {
		# Docker
		if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
			throw 'Docker fehlt. Bitte zuerst Docker Desktop installieren: https://docs.docker.com/get-started/get-docker/'
		}
		docker info *> $null
		if ($LASTEXITCODE -ne 0) { throw 'Docker antwortet nicht. Bitte Docker Desktop starten und warten, bis es bereit ist.' }

		# Zielordner
		if (Test-Path -LiteralPath (Join-Path $ziel '.git')) {
			throw "$ziel ist ein Git-Ordner. Dort bitte mit git pull und docker compose up -d --build aktualisieren."
		}
		$compose = Join-Path $ziel 'docker-compose.yml'
		if ((Test-Path -LiteralPath $ziel) -and (Get-ChildItem -LiteralPath $ziel -Force | Where-Object { $_.Name -ne '.env' }) -and
			-not ((Test-Path -LiteralPath $compose) -and (Select-String -LiteralPath $compose -Pattern '^name: vinylarchiv' -Quiet))) {
			throw "Der Ordner $ziel enth${ae}lt schon etwas anderes. Mit `$env:VINYL_DIR einen anderen Ordner angeben."
		}
		New-Item -ItemType Directory -Path $tmp -ErrorAction Stop | Out-Null

		# GitHub-Programm: installiertes nehmen oder voruebergehend herunterladen
		$gh = 'gh'
		if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
			Sag "Lade das GitHub-Programm (nur f${ue}r den Download, wird danach gel${oe}scht)"
			$cpu = if ("$env:PROCESSOR_ARCHITECTURE $env:PROCESSOR_ARCHITEW6432" -match 'ARM64') { 'arm64' } else { 'amd64' }
			$v = (Invoke-RestMethod 'https://api.github.com/repos/cli/cli/releases/latest' -ErrorAction Stop).tag_name.TrimStart('v')
			$name = "gh_${v}_windows_$cpu.zip"
			$basis = "https://github.com/cli/cli/releases/download/v$v"
			$zip = Join-Path $tmp $name
			$summen = Join-Path $tmp 'summen.txt'
			Invoke-WebRequest "$basis/$name" -OutFile $zip -UseBasicParsing -ErrorAction Stop
			Invoke-WebRequest "$basis/gh_${v}_checksums.txt" -OutFile $summen -UseBasicParsing -ErrorAction Stop
			$soll = (Get-Content -LiteralPath $summen | Where-Object { $_.EndsWith(" $name") }) -split '\s+' | Select-Object -First 1
			$ist = (Get-FileHash -LiteralPath $zip -Algorithm SHA256 -ErrorAction Stop).Hash
			if (-not $soll -or $ist -ne $soll) { throw "Die Pr${ue}fsumme des GitHub-Programms stimmt nicht." }
			Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $tmp 'gh') -ErrorAction Stop
			$gh = (Get-ChildItem -Path (Join-Path $tmp 'gh') -Recurse -Filter 'gh.exe' | Select-Object -First 1).FullName
			if (-not $gh) { throw 'Das GitHub-Programm wurde nicht gefunden.' }
		}

		# Anmelden
		& $gh auth token --hostname github.com *> $null
		if ($LASTEXITCODE -ne 0) {
			Sag "Einmalig bei GitHub anmelden: die Adresse unten im Browser ${oe}ffnen und den Code eingeben"
			$vorher = $env:GH_PROMPT_DISABLED
			$env:GH_PROMPT_DISABLED = '1'
			& $gh auth login --hostname github.com --git-protocol https --web | Out-Host
			$code = $LASTEXITCODE
			$env:GH_PROMPT_DISABLED = $vorher
			if ($code -ne 0) { throw 'Die Anmeldung bei GitHub hat nicht geklappt.' }
		}
		$version = & $gh release view -R $repo --json tagName -q .tagName
		if ($LASTEXITCODE -ne 0 -or -not $version) {
			throw 'Kein Zugriff auf das Vinylarchiv. Hast du die Einladung auf GitHub angenommen und bist mit dem eingeladenen Konto angemeldet? Konto wechseln: gh auth logout, dann noch einmal starten.'
		}

		# Herunterladen und entpacken
		Sag "Lade Vinylarchiv $version"
		$appZip = Join-Path $tmp 'app.zip'
		& $gh release download $version -R $repo --archive=zip -O $appZip | Out-Host
		if ($LASTEXITCODE -ne 0) { throw 'Der Download hat nicht geklappt.' }
		Expand-Archive -LiteralPath $appZip -DestinationPath (Join-Path $tmp 'app') -ErrorAction Stop
		$neu = (Get-ChildItem -LiteralPath (Join-Path $tmp 'app') -Directory | Select-Object -First 1).FullName
		if (-not $neu -or -not (Test-Path -LiteralPath (Join-Path $neu 'docker-compose.yml'))) { throw "Der Download ist unvollst${ae}ndig." }

		# Einstellungen: behalten, aus frueherer Installation (z. B. per ZIP) uebernehmen oder Vorlage nehmen
		New-Item -ItemType Directory -Path $ziel -Force -ErrorAction Stop | Out-Null
		if (-not (Test-Path -LiteralPath $envDatei)) {
			$alt = docker ps -a --filter "label=com.docker.compose.project=$projekt" --format '{{json .Labels}}' |
				ForEach-Object { if ($_ -match 'com\.docker\.compose\.project\.working_dir=([^,"]+)') { $Matches[1] -replace '\\\\', '\' } } |
				Select-Object -First 1
			if ($alt -and (Test-Path -LiteralPath (Join-Path $alt '.env'))) {
				Copy-Item -LiteralPath (Join-Path $alt '.env') -Destination $envDatei -ErrorAction Stop
				Write-Host "Deine Einstellungen (.env) aus $alt sind ${ue}bernommen."
			} else {
				Copy-Item -LiteralPath (Join-Path $neu '.env.example') -Destination $envDatei -ErrorAction Stop
			}
		}

		# Belegte Ports vor dem Bauen melden
		foreach ($port in (Wert 'HTTP_PORT' '8484'), (Wert 'HTTPS_PORT' '8443')) {
			$eigene = @(docker ps -q --filter "publish=$port" --filter "label=com.docker.compose.project=$projekt")
			$fremd = @(docker ps -q --filter "publish=$port") | Where-Object { $eigene -notcontains $_ }
			if ($fremd) { throw "Port $port ist schon von einem anderen Container belegt. In $envDatei bei HTTP_PORT und HTTPS_PORT andere Ports eintragen und noch einmal starten." }
		}

		# Nur Programmdateien ersetzen, alles andere im Ordner bleibt liegen
		foreach ($d in 'src', 'static', 'scripts', 'proxy') {
			$pfad = Join-Path $ziel $d
			if (Test-Path -LiteralPath $pfad) { Remove-Item -LiteralPath $pfad -Recurse -Force -ErrorAction Stop }
		}
		Get-ChildItem -LiteralPath $neu -Force | Copy-Item -Destination $ziel -Recurse -Force -ErrorAction Stop

		Sag 'Baue und starte die App (beim ersten Mal ein paar Minuten)'
		Push-Location -LiteralPath $ziel
		try {
			docker compose up -d --build --wait | Out-Host
			if ($LASTEXITCODE -ne 0) { throw "Die App ist nicht gestartet. Mehr dazu zeigt in ${ziel}: docker compose logs" }
		} finally { Pop-Location }

		Sag "Fertig: Vinylarchiv $version l${ae}uft auf http://localhost:$(Wert 'HTTP_PORT' '8484')"
		Write-Host "Ordner: $ziel (Discogs-Token usw. in der Datei .env eintragen, danach dort: docker compose up -d)"
		Write-Host "Zum Aktualisieren denselben Befehl noch einmal ausf${ue}hren."
	} catch {
		Write-Host "`nAbgebrochen: $($_.Exception.Message)" -ForegroundColor Red
	} finally {
		if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
	}
}

Install-Vinylarchiv
