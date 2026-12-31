#!/bin/sh
# Vinylarchiv installieren oder aktualisieren (Linux und Mac).
# Holt die neueste Version aus dem privaten Repository (GitHub-Anmeldung mit Einladung nötig)
# und startet sie mit Docker. Deine Sammlung und deine .env bleiben beim Aktualisieren erhalten.
# Anderer Ordner als ~/vinylarchiv: vorher VINYL_DIR setzen.

set -eu

REPO=Blockice123/vinylarchiv
ZIEL=${VINYL_DIR:-$HOME/vinylarchiv}
PROJEKT=${COMPOSE_PROJECT_NAME:-vinylarchiv}
TMP=

sag() { printf '\n\033[1m%s\033[0m\n' "$*"; }
fehler() { printf '\n\033[31mAbgebrochen:\033[0m %s\n' "$*" >&2; exit 1; }
aufraeumen() { if [ -n "$TMP" ]; then rm -rf "$TMP"; fi; }

pruefe_docker() {
	command -v docker >/dev/null 2>&1 ||
		fehler "Docker fehlt. Bitte zuerst installieren: https://docs.docker.com/get-started/get-docker/"
	docker compose version >/dev/null 2>&1 || fehler "Docker Compose fehlt: https://docs.docker.com/compose/install/"
	docker info >/dev/null 2>&1 ||
		fehler "Docker antwortet nicht. Am Mac Docker Desktop starten. Unter Linux läuft der Dienst nicht, oder dein Benutzer darf Docker nicht verwenden: https://docs.docker.com/engine/install/linux-postinstall/"
}

pruefe_ziel() {
	[ ! -e "$ZIEL/.git" ] || fehler "$ZIEL ist ein Git-Ordner. Dort bitte mit git pull und docker compose up -d --build aktualisieren."
	if [ -d "$ZIEL" ] && [ -n "$(ls -A "$ZIEL" | grep -vx '\.env')" ] && ! grep -qs '^name: vinylarchiv' "$ZIEL/docker-compose.yml"; then
		fehler "Der Ordner $ZIEL enthält schon etwas anderes. Mit VINYL_DIR einen anderen Ordner angeben."
	fi
}

# Nimmt das installierte GitHub-Programm oder lädt es vorübergehend herunter
hole_gh() {
	if command -v gh >/dev/null 2>&1; then GH=gh; return; fi
	sag "Lade das GitHub-Programm (nur für den Download, wird danach gelöscht)"
	case $(uname -m) in
		x86_64 | amd64) cpu=amd64 ;;
		arm64 | aarch64) cpu=arm64 ;;
		armv6l | armv7l) cpu=armv6 ;;
		*) fehler "Unbekannter Prozessor $(uname -m). Bitte https://cli.github.com installieren und noch einmal starten." ;;
	esac
	case $(uname -s) in
		Darwin) name=macOS_$cpu.zip ;;
		Linux) name=linux_$cpu.tar.gz ;;
		*) fehler "Dieses Skript ist für Linux und Mac." ;;
	esac
	url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/cli/cli/releases/latest)
	v=${url##*/v}
	datei=gh_${v}_$name
	basis=https://github.com/cli/cli/releases/download/v$v
	curl -fsSL -o "$TMP/$datei" "$basis/$datei"
	curl -fsSL -o "$TMP/summen" "$basis/gh_${v}_checksums.txt"
	grep " $datei\$" "$TMP/summen" >"$TMP/summe" || fehler "Keine Prüfsumme für $datei gefunden."
	if command -v sha256sum >/dev/null 2>&1; then
		(cd "$TMP" && sha256sum -c summe >/dev/null) || fehler "Die Prüfsumme des GitHub-Programms stimmt nicht."
	else
		(cd "$TMP" && shasum -a 256 -c summe >/dev/null) || fehler "Die Prüfsumme des GitHub-Programms stimmt nicht."
	fi
	mkdir "$TMP/gh"
	case $datei in
		*.zip) unzip -q "$TMP/$datei" -d "$TMP/gh" ;;
		*) tar -xzf "$TMP/$datei" -C "$TMP/gh" ;;
	esac
	GH=$(echo "$TMP"/gh/*/bin/gh)
}

anmelden() {
	if ! "$GH" auth token --hostname github.com >/dev/null 2>&1; then
		sag "Einmalig bei GitHub anmelden: die Adresse unten im Browser öffnen und den Code eingeben"
		GH_PROMPT_DISABLED=1 "$GH" auth login --hostname github.com --git-protocol https --web </dev/null ||
			fehler "Die Anmeldung bei GitHub hat nicht geklappt."
	fi
	VERSION=$("$GH" release view -R "$REPO" --json tagName -q .tagName </dev/null) ||
		fehler "Kein Zugriff auf das Vinylarchiv. Hast du die Einladung auf GitHub angenommen und bist mit dem eingeladenen Konto angemeldet? Konto wechseln: gh auth logout, dann noch einmal starten."
}

# Belegte Ports vor dem Bauen melden, statt am Ende zu scheitern
pruefe_ports() {
	for port in "$(wert HTTP_PORT 8484)" "$(wert HTTPS_PORT 8443)"; do
		wer=$(docker ps --filter "publish=$port" --format '{{.Label "com.docker.compose.project"}} {{.Names}}' | grep -v "^$PROJEKT " | head -n 1 || true)
		[ -z "$wer" ] || fehler "Port $port ist schon belegt (Container ${wer#* }). In $ZIEL/.env bei HTTP_PORT und HTTPS_PORT andere Ports eintragen und noch einmal starten."
	done
}

wert() {
	w=$(sed -n "s/^$1=//p" "$ZIEL/.env" | tail -n 1 | tr -d "\r\"' ")
	echo "${w:-$2}"
}

hauptteil() {
	pruefe_docker
	pruefe_ziel
	TMP=$(mktemp -d)
	trap aufraeumen EXIT
	trap 'exit 130' INT TERM
	hole_gh
	anmelden

	sag "Lade Vinylarchiv $VERSION"
	"$GH" release download "$VERSION" -R "$REPO" --archive=tar.gz -O "$TMP/app.tar.gz" </dev/null
	mkdir "$TMP/app"
	tar -xzf "$TMP/app.tar.gz" -C "$TMP/app" --strip-components=1
	[ -f "$TMP/app/docker-compose.yml" ] || fehler "Der Download ist unvollständig."

	# Frühere Installation aus einem anderen Ordner (z. B. per ZIP): deren .env übernehmen
	alt=$(docker ps -a --filter "label=com.docker.compose.project=$PROJEKT" --format '{{.Label "com.docker.compose.project.working_dir"}}' | head -n 1)
	mkdir -p "$ZIEL"
	if [ ! -f "$ZIEL/.env" ]; then
		if [ -n "$alt" ] && [ -f "$alt/.env" ]; then
			cp "$alt/.env" "$ZIEL/.env"
			echo "Deine Einstellungen (.env) aus $alt sind übernommen."
		else
			cp "$TMP/app/.env.example" "$ZIEL/.env"
		fi
		chmod 600 "$ZIEL/.env"
	fi
	pruefe_ports

	# Nur Programmdateien ersetzen, alles andere im Ordner bleibt liegen
	for d in src static scripts proxy; do rm -rf "${ZIEL:?}/$d"; done
	cp -R "$TMP/app/." "$ZIEL/"

	sag "Baue und starte die App (beim ersten Mal ein paar Minuten)"
	cd "$ZIEL"
	docker compose up -d --build --wait </dev/null ||
		fehler "Die App ist nicht gestartet. Mehr dazu zeigt: cd \"$ZIEL\" && docker compose logs"

	sag "Fertig: Vinylarchiv $VERSION läuft auf http://localhost:$(wert HTTP_PORT 8484)"
	echo "Ordner: $ZIEL (Discogs-Token usw. in der Datei .env eintragen, danach dort: docker compose up -d)"
	echo "Zum Aktualisieren denselben Befehl noch einmal ausführen."
}

hauptteil
