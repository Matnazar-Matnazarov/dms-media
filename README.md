# dms-media

A desktop media card for [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell). It follows whichever MPRIS player is active: Spotify, Firefox, Chrome, mpv, VLC and the rest.

<p align="center"><img src="docs/card.png" width="380" alt="Now Playing card with cover art, title, artist, shuffle, previous, pause, next, repeat and a seekbar"></p>

## Features

- **Cover art, title and artist.** Long titles scroll slowly instead of being cut off.
- **Transport:** previous, play/pause, next, plus shuffle and repeat when the player offers them.
- **Seekbar** with elapsed and total time (`h:mm:ss` past an hour).
- **Scroll over the card** to change the player's volume.
- **Blurred cover backdrop** and card opacity, both adjustable.
- **Hides itself** a moment after nothing plays, so the card does not flicker between tracks.
- **Cheap.** It uses DMS's own media controller and seekbar. Nothing polls, and nothing animates while the card is hidden or paused.

## Install

```sh
git clone https://github.com/Matnazar-Matnazarov/dms-media ~/.config/dms/plugins/dmsMedia
dms ipc call plugin-scan scan && dms ipc call plugins enable dmsMedia
```

Then add **Now Playing** in **Settings → Desktop Widgets**. Card opacity and the backdrop are in the plugin settings. Needs DMS 2.0 or newer.

MIT © Matnazar Matnazarov
