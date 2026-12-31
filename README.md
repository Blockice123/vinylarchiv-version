# Vinylarchiv installieren und aktualisieren

Ein Befehl für beides. Du brauchst:

- **Docker:** unter Windows und Mac [Docker Desktop](https://docs.docker.com/get-started/get-docker/) (muss laufen), unter Linux Docker mit Compose.
- **Ein GitHub-Konto mit Einladung** zum [Vinylarchiv](https://github.com/Blockice123/vinylarchiv). Die Einladung zuerst annehmen; ohne sie zeigt GitHub „404“.

**Mac und Linux**, im Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/Blockice123/vinylarchiv-version/main/install.sh | sh
```

**Windows**, in der PowerShell:

```powershell
irm https://raw.githubusercontent.com/Blockice123/vinylarchiv-version/main/install.ps1 | iex
```

Beim ersten Mal zeigt der Befehl eine Adresse und einen Code: Adresse im Browser öffnen, anmelden, Code eingeben. Danach läuft alles von selbst, beim ersten Mal ein paar Minuten. Dann **http://localhost:8484** öffnen.

Die App liegt im Ordner `vinylarchiv` in deinem Benutzerordner. Dort stehen in der Datei `.env` deine eigenen Werte, zum Beispiel der Discogs-Token.

## Aktualisieren

Welche Version du hast, steht in der App ganz unten unter **Zahnrad**. Die neueste Nummer steht in [version.json](version.json).

1. Vorher sicherheitshalber: **Zahnrad → Daten → Sicherung herunterladen**.
2. Denselben Befehl wie oben noch einmal ausführen und danach die App neu laden.

Deine Sammlung und deine `.env` bleiben erhalten. Das gilt auch, wenn du die App bisher als ZIP heruntergeladen hast: Der Befehl übernimmt die `.env` aus dem alten Ordner, solange es ihn noch gibt. Danach kannst du ihn löschen.

Führe nie `docker compose down -v` aus, das löscht auch die Sammlung.

## Gut zu wissen

- Die Anmeldung bleibt auf deinem Rechner gespeichert, damit das nächste Update ohne Code geht. Entziehen kannst du sie auf GitHub unter **Settings → Applications → Authorized OAuth Apps → GitHub CLI**.
- Sind die Ports 8484 oder 8443 belegt, sagt der Befehl das. Dann in der `.env` andere eintragen und ihn noch einmal ausführen.
- Was der Befehl tut, steht in [install.sh](install.sh) und [install.ps1](install.ps1).
