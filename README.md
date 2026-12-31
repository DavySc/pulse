# pulse

A FLAC player for the terminal, written in Blood. For 64-bit Windows 10 and 11: sound goes out through `winmm`.

## Install

1. Copy `pulse-VERSION-windows-x64.zip` to the computer and extract all of it.
2. Double-click `install.cmd`. If Windows warns that it does not know the file, choose More info, Run anyway.
3. Start pulse from the Start menu, or open a new terminal and type `pulse`.

It needs no administrator and nothing else installed. It goes to `%LOCALAPPDATA%\Programs\pulse`; run
`uninstall.cmd` there to remove it. `pulse.exe` also works alone,
from anywhere. The volume is remembered in `%LOCALAPPDATA%\pulse\volume.txt` and the place in
the music in `session.txt` beside it; uninstalling removes them too.

An installed pulse updates itself: when it starts it looks for a newer release, at most once a day, and the new
version is there the next time it starts. `%LOCALAPPDATA%\pulse\update.txt` says how the last look went. To stop
this, set the environment variable `PULSE_NO_UPDATE` to 1. A `pulse.exe` on its own does not update.

```sh
pulse                          # your Music folder
pulse ALBUM_FOLDER song.flac
```

| Key | |
|---|---|
| enter, space | play the selected song, pause |
| n p | next, previous |
| ← → or h l, H L | seek 5 seconds, 30 seconds |
| - + m | volume, mute; remembered for the next time |
| a, A | put the selected song in the queue, or its whole album |
| tab | see the queue, and back; there x removes a song, and J and K move it down and up |
| v | ReplayGain: level albums, songs, or off |
| s, r | shuffle; repeat all, one, off |
| / | find in titles, artists and albums; esc clears it |
| c | go to the song that plays |
| ? q | keys, quit |

The mouse works too: click the bar to seek, click a song twice to play it.

- The colours follow the cover of the song that plays.
- The queue plays first, then the album or the shuffle goes on where it was.
- pulse starts where it was, paused, with the same queue: press space to go on. A single song that was asked for by
  name plays at once, and leaves that place alone.
- Songs that are added, changed or removed while pulse runs show up by themselves within seconds. A song that plays
  goes on to its end, even if its file is gone.
- ReplayGain needs tags in the files, which programs such as foobar2000 can add. Songs without them, and all songs
  when it is off, are played exactly as they are in the file.

## Listening together (a first try)

Everybody hears the same at the same moment, out of the songs of all of them. On a home network:

```sh
pulse --jam                 # shows a code
pulse --join PULSE-...      # on the other computer
```

The host lets each one in with y. Then all see one list, with whose each song is. Enter adds a song for everybody,
A its album, space pauses and n skips; volume and mute are your own. Songs that someone adds or deletes come and go
for all. What you do not have is sent to you while it is
needed, is only in memory, and is gone when you leave. To share less, give a folder: `pulse --jam FOLDER`.

- Others see titles, artists and albums, and can hear those songs while they are in. File names, folders, comments and
  all other files stay unseen. A changed pulse could keep what it hears, so do this with friends.
- `--jam` only works on home and private networks, on port 7857. The first time, Windows asks the host whether pulse
  may be reached: allow it for private networks.
- Between homes it can go over a server of your own, with `pulse --online`: see [docs/relay.md](docs/relay.md).
- What goes from one to the other is encrypted, whatever is in between. No expert has looked at that yet.
- Not there yet: jumping, changing the order of the queue, covers of other people's songs, coming back by itself after
  a lost connection, and songs that follow each other without a gap.
- In a jam a sample is left out or doubled now and then to stay in step. Outside a jam songs play exactly as they are.

## Where the memory goes

A song is never loaded, except those of others in a jam. `stream.blood` keeps a window of 64 KB on the file (more for very large blocks) and
one decoded block; `device.blood` keeps 0.4 s of sound, which the spectrum reads back instead of keeping a
copy. All names in the library share one pool of text. Of
a cover only 64 by 64 pixels are kept (`cover.blood`), and of the waveform 256 numbers (`waveform.blood`).

## Build

`blood build pulse.main -o pulse.exe` makes the program for the processor it is built on. `dist.ps1` makes the
zip, with a program that also starts on older ones.

To release, raise the version in `package.blood` and `main.blood` and get that into `main`. GitHub then builds,
tests and publishes it (`.github/workflows/build.yml`), and installed copies pick it up.

## The files

- `stream.blood`: finds frames, decodes, seeks to an exact sample, skips damage
- `library.blood`: tags, folders, order
- `refresh.blood`: following what changes in the folders
- `device.blood`: the sound card
- `player.blood`: the queue, and songs that follow each other without a gap
- `cover.blood`, `waveform.blood`: the picture, and the shape of the song in the seek bar
- `settings.blood`, `session.blood`: the volume and the place, from one session to the next
- `loudness.blood`: ReplayGain
- `jam.blood` and the other files that start with `jam`: listening together. `spec` has its rules in TLA+
- `relay.blood`, `web_line.blood`: the relay for a server, which also is a program of its own
- `theme.blood`: the colours, and how they follow the cover
- `updates.blood`, `update.ps1`: newer versions
- `spectrum.blood`, `app.blood`, `view.blood`, `main.blood`: the bars, the keys, the looks, the start
