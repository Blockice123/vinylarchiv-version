# Install and update Vinylarchiv

*[Deutsche Version](README.md)*

The easiest way is a single command, which also updates the app. If you use Portainer, go to [With Portainer](#with-portainer).

The app starts in German. To switch, open the **gear icon** and choose **English** under **Sprache / Language**.

## With one command

You need:

- **Docker:** [Docker Desktop](https://docs.docker.com/get-started/get-docker/) on Windows and Mac (it must be running), Docker with Compose on Linux.
- **A GitHub account with an invitation** to [Vinylarchiv](https://github.com/Blockice123/vinylarchiv). Accept the invitation first; without it, GitHub shows “404”.

**Mac and Linux**, in the terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/Blockice123/vinylarchiv-version/main/install.sh | sh
```

**Windows**, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/Blockice123/vinylarchiv-version/main/install.ps1 | iex
```

The first time, the command shows an address and a code: open the address in your browser, sign in and enter the code. Everything else runs by itself and takes a few minutes the first time. Then open **http://localhost:8484**. The messages of this command are in German.

The app is in the folder `vinylarchiv` in your user folder. Your own values, such as the Discogs token, are in the file `.env` there.

## With Portainer

If you already manage Docker with [Portainer](https://www.portainer.io), you only paste a text. The app comes as a ready-made image for Intel, AMD and ARM.

1. In Portainer, open **Stacks → Add stack** and enter `vinylarchiv` as the name. Do not change the name later, your collection depends on it.
2. Paste this text into the **Web editor**:

   ```yaml
   # Vinylarchiv for Portainer: Stacks → Add stack → name "vinylarchiv" → paste all of this → Deploy the stack
   # Then open http://COMPUTER-ADDRESS:8484. Your own values are optional and go under "Environment variables".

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
         - vinyl-data:/data # the collection, do not delete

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
         - vinyl-caddy-data:/data # contains the certificate authority, do not delete
         - vinyl-caddy-config:/config

   volumes:
     vinyl-data:
     vinyl-caddy-data:
     vinyl-caddy-config:
   ```

3. Click **Deploy the stack**. After one or two minutes, open **http://ADDRESS:8484**; `ADDRESS` is the address of the computer running Portainer.

**Your own values** are optional. Add them in the stack under **Environment variables** with **Add an environment variable** and update the stack:

| Name | Value |
|---|---|
| `DISCOGS_TOKEN` | your token from [discogs.com](https://www.discogs.com/settings/developers), for search, barcode and market prices |
| `MUSICBRAINZ_CONTACT` | your email address, for missing studio albums |
| `VINYL_HOST` | address of the computer, e.g. `192.168.178.20`, for the live camera on the phone |
| `SEED_DEMO` | `0` if you do not want example records (enter it before the first start) |
| `TZ` | your time zone, e.g. `Europe/London`, if it is not `Europe/Berlin` |
| `HTTP_PORT` / `HTTPS_PORT` | other ports if 8484 or 8443 are in use |
| `UPDATE_URL` | `aus` (German for “off”) if the app should not look for new versions |

**Updating:** first use **gear icon → Data → Download backup** in the app. Then open the stack in Portainer, click **Update the stack** in the **Editor**, switch on **Re-pull image and redeploy** and confirm. Your collection and values are kept.

**Deleting:** if you remove the stack, the collection is kept as long as the volumes `vinylarchiv_…` remain. The app has no login, so do not open the ports to the internet.

**Previously installed with the command above?** Both at the same time do not work. First download a backup, then run `docker compose down` once in the folder `vinylarchiv` (without `-v`) and create the stack with the same name `vinylarchiv`. It takes over the existing collection. Enter the values from `.env` under **Environment variables**.

## Updating (one-command installation)

Your version is shown at the very bottom of the app's settings (**gear icon**). The latest number is in [version.json](version.json).

1. To be safe, first use **gear icon → Data → Download backup**.
2. Run the same command as above again, then reload the app.

Your collection and your `.env` are kept. This also applies if you downloaded the app as a ZIP before: the command takes over the `.env` from the old folder as long as it still exists. You can delete that folder afterwards.

Never run `docker compose down -v`, it also deletes the collection.

## Good to know

- The sign-in is stored on your computer so that the next update works without a code. You can revoke it on GitHub under **Settings → Applications → Authorized OAuth Apps → GitHub CLI**.
- If ports 8484 or 8443 are in use, the command tells you. Enter others in `.env` and run it again.
- What the command does is written in [install.sh](install.sh) and [install.ps1](install.ps1).
