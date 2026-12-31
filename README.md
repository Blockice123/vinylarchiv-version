# Vinylarchiv aktualisieren

Welche Version du hast, steht in der App ganz unten unter **Zahnrad**. Die neueste Versionsnummer steht hier in [version.json](version.json).

1. Vorher sicherheitshalber: **Zahnrad → Daten → Sicherung herunterladen**.
2. Bei GitHub anmelden, das [Vinylarchiv](https://github.com/Blockice123/vinylarchiv) öffnen, **Code → Download ZIP** klicken und die Datei in einen neuen Ordner entpacken. Die Seite siehst du nur mit Einladung; ohne zeigt GitHub „404“.
3. Falls du eine Datei `.env` angelegt hast, kopiere sie aus dem alten in den neuen Ordner. Sie ist eventuell versteckt: am Mac im Finder mit **Cmd + Umschalt + Punkt** einblenden, unter Linux meist mit **Strg + H**.
4. Ein Terminal im neuen Ordner öffnen (dort, wo `docker-compose.yml` liegt) und eingeben:

   ```bash
   docker compose up -d --build
   ```

5. Nach ein paar Minuten die App neu laden. Unter **Zahnrad** steht jetzt die neue Version. Den alten Ordner kannst du löschen.

Mit Git ersetzt `git pull` im bisherigen Ordner die Schritte 2 und 3.

Deine Sammlung liegt nicht im Ordner, sondern in einem Docker-Volume, und bleibt erhalten. Führe aber nie `docker compose down -v` aus, das löscht auch die Sammlung.
