# Vinylarchiv installieren und aktualisieren

*[English version](README.en.md)*

Am einfachsten mit einem Befehl, der auch aktualisiert. Wer Portainer benutzt, nimmt [Mit Portainer](#mit-portainer).

## Mit einem Befehl

Du brauchst:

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

## Mit Portainer

Wer Docker schon über [Portainer](https://www.portainer.io) verwaltet, fügt dort nur einen Text ein. Die App kommt als fertiges Image für Intel, AMD und ARM.

1. In Portainer **Stacks → Add stack** öffnen und als Namen `vinylarchiv` eintragen. Den Namen später nicht ändern, daran hängt deine Sammlung.
2. Bei **Web editor** diesen Text einfügen:

   ```yaml
   # Vinylarchiv für Portainer: Stacks → Add stack → Name „vinylarchiv“ → alles hier einfügen → Deploy the stack
   # Danach http://ADRESSE-DES-RECHNERS:8484 öffnen. Eigene Werte sind freiwillig und stehen unter „Environment variables“.

   services:
     app:
       image: ghcr.io/blockice123/vinylarchiv:latest
       pull_policy: always
       restart: unless-stopped
       environment:
         DISCOGS_TOKEN: ${DISCOGS_TOKEN:-}
         MUSICBRAINZ_CONTACT: ${MUSICBRAINZ_CONTACT:-}
         SEED_DEMO: ${SEED_DEMO:-1}
         UPDATE_URL: ${UPDATE_URL:-}
         TZ: ${TZ:-Europe/Berlin}
       volumes:
         - vinyl-data:/data # die Sammlung, nicht löschen

     proxy:
       image: ghcr.io/blockice123/vinylarchiv-proxy:latest
       pull_policy: always
       restart: unless-stopped
       depends_on:
         app:
           condition: service_healthy
       environment:
         VINYL_HOST: ${VINYL_HOST:-localhost}
       ports:
         - "${HTTP_PORT:-8484}:8484"
         - "${HTTPS_PORT:-8443}:8443"
       volumes:
         - vinyl-caddy-data:/data # enthält die eigene Zertifizierungsstelle, nicht löschen
         - vinyl-caddy-config:/config

   volumes:
     vinyl-data:
     vinyl-caddy-data:
     vinyl-caddy-config:
   ```

3. Auf **Deploy the stack** klicken. Nach ein bis zwei Minuten **http://ADRESSE:8484** öffnen; `ADRESSE` ist die Adresse des Rechners, auf dem Portainer läuft.

**Eigene Werte** sind freiwillig. Beim Stack unter **Environment variables** mit **Add an environment variable** anlegen und den Stack aktualisieren:

| Name | Wert |
|---|---|
| `DISCOGS_TOKEN` | dein Token von [discogs.com](https://www.discogs.com/settings/developers), für Suche, Barcode und Marktpreise |
| `MUSICBRAINZ_CONTACT` | deine E-Mail-Adresse, für fehlende Studioalben |
| `VINYL_HOST` | Adresse des Rechners, z. B. `192.168.178.20`, für die Live-Kamera am Handy |
| `SEED_DEMO` | `0`, wenn du keine Beispielplatten willst (schon vor dem ersten Start eintragen) |
| `TZ` | deine Zeitzone, z. B. `Europe/London`, falls nicht `Europe/Berlin` |
| `HTTP_PORT` / `HTTPS_PORT` | andere Ports, falls 8484 oder 8443 belegt sind |
| `UPDATE_URL` | `aus`, wenn die App nicht nach neuen Versionen schauen soll |

**Aktualisieren:** vorher in der App **Zahnrad → Daten → Sicherung herunterladen**. Dann in Portainer den Stack öffnen, im **Editor** auf **Update the stack** klicken, **Re-pull image and redeploy** einschalten und bestätigen. Sammlung und Werte bleiben erhalten.

**Löschen:** Wer den Stack entfernt, behält die Sammlung, solange die Volumes `vinylarchiv_…` bleiben. Die App hat keine Anmeldung, gib die Ports deshalb nicht ins Internet frei.

**Bisher mit dem Befehl oben installiert?** Beides gleichzeitig geht nicht. Zuerst eine Sicherung herunterladen, dann im Ordner `vinylarchiv` einmal `docker compose down` ausführen (ohne `-v`) und den Stack mit demselben Namen `vinylarchiv` anlegen. Er übernimmt die vorhandene Sammlung. Die Werte aus der `.env` trägst du unter **Environment variables** ein.

## Aktualisieren (Installation mit einem Befehl)

Welche Version du hast, steht in der App ganz unten unter **Zahnrad**. Die neueste Nummer steht in [version.json](version.json).

1. Vorher sicherheitshalber: **Zahnrad → Daten → Sicherung herunterladen**.
2. Denselben Befehl wie oben noch einmal ausführen und danach die App neu laden.

Deine Sammlung und deine `.env` bleiben erhalten. Das gilt auch, wenn du die App bisher als ZIP heruntergeladen hast: Der Befehl übernimmt die `.env` aus dem alten Ordner, solange es ihn noch gibt. Danach kannst du ihn löschen.

Führe nie `docker compose down -v` aus, das löscht auch die Sammlung.

## Gut zu wissen

- Die Anmeldung bleibt auf deinem Rechner gespeichert, damit das nächste Update ohne Code geht. Entziehen kannst du sie auf GitHub unter **Settings → Applications → Authorized OAuth Apps → GitHub CLI**.
- Sind die Ports 8484 oder 8443 belegt, sagt der Befehl das. Dann in der `.env` andere eintragen und ihn noch einmal ausführen.
- Was der Befehl tut, steht in [install.sh](install.sh) und [install.ps1](install.ps1).
