# Listening together: a first design

Draft, 31 December 2026, against pulse 0.4.0. Nothing here is built. **Assumption** marks what was not measured or
looked up; section 9 lists what to check first.

**In short.** Everybody plays their own files. One pulse, the host, decides what plays and when, and the others
follow. Only short messages travel, never sound. The first version works in one house, or between houses over a
private network such as Tailscale that the friends set up themselves. It aims at being within a tenth of a second,
which is right for friends who are apart, and not at two loudspeakers in one room.

## 1. The experience

- **Friends far apart.** Anna starts a session and sends a code by chat. Bram and Chris paste it into their pulse.
  All three hear the same album from their own files, and talk about it on the phone. Bram presses `n`; a moment
  later all three hear the next song.
- **Same house, different rooms.** The same, without anything to set up first, on the home network.
- **Same room, headphones.** The same again. Nobody hears another's sound.
- **Same room, loudspeakers.** One pulse makes the sound and the others are remote controls that add songs. This
  needs no tight timing: the others mute theirs with `m`. Several computers sounding as one is a later step, if ever
  (section 2.4).

Out of scope at first: sending sound, chat and voice, strangers and public rooms, finding sessions by themselves,
more than 8 listeners, phones, passing the host's role on.

## 2. The decisions that shape everything

### 2.1 Does everybody need the file?

| | Everybody has the file | The host sends the sound |
|---|---|---|
| Traffic for each listener | a few hundred bytes now and then | about 1 Mbit/s as FLAC (**assumption**; CD sound is 1.4 Mbit/s before compression), or 450 MB an hour |
| The host's upload | nothing to speak of | that, times the number of listeners |
| Quality | each their own file, exactly | as the host has it |
| Someone lacks a song | they hear silence | they hear it |
| Rights | no music is copied or sent | music is copied and sent to others |
| Work | matching songs | sending, buffering, catching up |

Sending music to other people is a different act from playing your own copy. In the EU, communicating a work to the
public is reserved to its makers ([Directive 2001/29, article 3](https://eur-lex.europa.eu/eli/dir/2001/29/oj)).
A small circle of friends may fall outside "the public", but I did not establish that, and rules differ by country.
This is not legal advice; ask someone who knows before building it, above all for a public program.

**Recommendation: everybody has the file.** [Syncplay](https://syncplay.pl/about/syncplay/) does the same for
films: "each user must have their own copy of the media to be played". The price is real: it is only fun for friends
whose collections overlap.

### 2.2 Who connects to whom?

A home router lets connections out but not in, so two people at home cannot simply call each other.

| | How | For | Against |
|---|---|---|---|
| Everybody to everybody | each pulse talks to each other one | nobody is special | many connections, and all must agree on the order of commands |
| **One host, reached directly** | guests connect to the host's computer | simple, no server | works at home; over the internet the host must open a port in the router, or use a private network |
| One host, with hole punching | both sides send at the same moment, so that both routers let the other in | usually no relay | needs a meeting place on the internet to exchange addresses, and a relay for when it fails |
| A relay | everybody connects outward to a small server | works nearly everywhere | someone runs, pays for and answers for a server |

Hole punching is not a way around having a server. The two sides must
[know each other's address beforehand](https://tailscale.com/blog/how-nat-traversal-works). It also fails for some:
one large measurement, of another network, found [70% ± 7.1%](https://arxiv.org/abs/2510.27500) success, while
Tailscale, with many more tricks, reports [over 90%](https://tailscale.com/blog/nat-traversal-improvements-pt-1).

**Recommendation: one host, reached directly.** At home that is enough. Far apart, the friends install a private
network such as Tailscale or WireGuard, which gives each computer an address the others can reach *and* encrypts
everything. pulse then needs no server and no cryptography of its own to keep things private. If that proves too
much to ask of friends, add a relay (step 3 in section 8). The messages stay the same; only the way they travel
changes.

Windows Firewall may ask the host for permission the first time, and
[older Microsoft documentation](https://technet.microsoft.com/library/cc766312.aspx) says that granting it takes an
administrator. pulse installs without one, so this must be tried. Guests only connect outward.

### 2.3 Who controls the music?

- **Only the host.** Clear, but the others are an audience.
- **Everybody.** Feels like being together; one person can annoy the rest.
- **Voting.** Too much for a handful of friends.

**Recommendation: everybody, with a switch for the host to keep it to themselves.** In both cases only the host
*decides*. Others ask, and the host puts what they ask in one order (section 3.6).

Shared: song, position, playing or paused, the queue. Each their own: volume, mute, ReplayGain. Repeat and shuffle
are the host's, since they are about the host's own library.

### 2.4 How tight must it be?

| Scenario | What gives it away | Aim |
|---|---|---|
| Far apart, talking on the phone | laughing at a line before the other hears it; the music leaking through the phone | within 100 ms (**assumption**: the call itself is later than that) |
| Same house, or one room with headphones | sound through a door | within 50 ms |
| Loudspeakers in one room | an echo; well before that, a hollow sound | under about 30 ms for no echo, near 1 ms to sound like one |

For music a second sound within some tens of milliseconds
[melts into the first](https://en.wikipedia.org/wiki/Precedence_effect), but it still colours it. Two things stand
in the way of the last row. pulse knows its position to 20 ms. And it cannot see what comes after Windows:
Bluetooth headphones were measured at [113 to 241 ms](https://www.rtings.com/headphones/learn/research/latency) of
extra delay. Two people can be perfectly in step on paper and a fifth of a second apart in the ear.

**Recommendation: aim for 100 ms, expect better, and promise nothing for loudspeakers in one room.** Give each
listener a setting "my sound is late by … ms" for Bluetooth.

## 3. The protocol

### 3.1 Roles

- **Host**: the pulse that started the session. It keeps the one true state, and its computer's clock is *session
  time*. It also listens, and follows its own state like everybody else.
- **Guest**: keeps a copy of the state, plays from it, and asks for changes.

A guest never acts on its own key press. It asks, and acts when the new state comes back. The interface shows at
once that the key was seen.

### 3.2 Starting and joining

1. `pulse --together` (or a key) opens a port and makes a random secret of 80 bits. It shows an invite code.
2. The code holds a version, one to three addresses with the port, and the secret, in letters and digits that are
   hard to confuse. That is about 29 characters for one address, made for pasting: `PULSE-7KQ2-…`.
3. The guest runs `pulse --join CODE`, which tries the addresses in turn.
4. Both prove that they know the secret without sending it (section 7.2).
5. The host sends the whole state. The guest compares clocks for about a second, then starts to play.

The code is valid as long as the session. A new session has a new one.

### 3.3 How messages look

One TCP connection for each guest. TCP delivers everything in order or breaks, which leaves little to go wrong. UDP
is only needed for hole punching.

A message is a length of 4 bytes (little-endian, at most 65,536), then UTF-8 text: the name of the message on the
first line, and a line for each field, `name value`. pulse keeps its session in the same way (`session.blood`), and
`clean` in `library.blood` already takes line breaks and other control characters out of text.

```
state
revision 42
playing yes
...
```

| Option | For | Against |
|---|---|---|
| **Lines of text** | readable when something is wrong; unknown lines are easy to pass over | somewhat larger |
| JSON | well known | needs a full and careful reader for untrusted input |
| Binary fields | smallest | hard to read; size does not matter here |

### 3.4 Messages

Times are whole microseconds of session time, unless noted. Positions are samples.

| Message | From | Fields | Meaning |
|---|---|---|---|
| `hello` | guest | `protocol`, `pulse` (version), `name`, `nonce` | who I am and what I speak |
| `challenge` | host | `protocol`, `pulse`, `session`, `nonce`, `proof` | the host's proof, and what it speaks |
| `prove` | guest | `proof`, `listener` (if joining again) | the guest's proof |
| `welcome` | host | `listener` (random number), `control` (`all` or `host`) | you are in; followed by `state` and `queue` |
| `refused` | host | `reason` (`version`, `code`, `full`), `protocol` | no, and why |
| `ping` | guest | `sent` (own clock) | what time is it there? |
| `pong` | host | `sent` (copied), `received`, `answered` | section 4.1 |
| `state` | host | `revision`, `playing`, `current` (entry), `sample`, `at`, `next` (entry or none), `next_at` | all there is to know in order to play |
| `queue` | host | `revision`, then entries | what comes later; only sent when it changes |
| `have` | guest | `entry`, `match` (`same`, `alike`, `none`) | can I play this? |
| `people` | host | for each: `listener`, `name`, `status` (`listening`, `missing`, `away`) | for the interface |
| `ask` | guest | `number`, `what`, and its fields (below) | please change something |
| `answer` | host | `number`, `result` (`done`, `late`, `not_allowed`, `full`) | what came of it |
| `bye` | both | `reason` (`left`, `ended`, `removed`) | on purpose, not a lost connection |

`state` means: *at session time `at`, sample `sample` of `current` is heard; from there it goes on at normal speed,
or stands still if not playing.* From that anybody can compute where the music is at any moment, however late the
message came.

An **entry** is a song in the session: `entry` (a number the host hands out and never uses again), `fingerprint`,
`rate`, `channels`, `bits`, `samples`, `title`, `artist`, `album`, `added_by`. The number matters: the same song can
be in the queue twice.

What one can **ask**:

| `what` | Fields | Notes |
|---|---|---|
| `skip` | `entry` | "I am done with *this* song", not "next" |
| `back` | `entry` | to its start, or to the one before |
| `seek` | `entry`, `sample` | |
| `set_playing` | `playing` | "it should be paused", not "switch" |
| `add` | the song's description, `before` (entry or none) | the host gives it a number |
| `remove`, `move` | `entry`, and `before` for `move` | |

### 3.5 States of a guest

```mermaid
stateDiagram-v2
    [*] --> Connecting: join with a code
    Connecting --> Refused: version, code, full
    Connecting --> Comparing: welcome and state
    Comparing --> Following: clock known
    Following --> Reconnecting: connection lost
    Reconnecting --> Comparing: back in
    Reconnecting --> Alone: 2 minutes without
    Following --> Alone: host ends, or I leave
    Refused --> [*]
    Alone --> [*]: an ordinary pulse again
```

Inside *Following*, the state and the guest's own library say what is heard:

| The state says | I have the song | I hear |
|---|---|---|
| playing, `at` still to come | yes | silence, then the start on time |
| playing | yes | the music |
| playing | no | silence, with the title shown; the next song may be there again |
| paused | either | silence |

The host has three states: *no session*, *open*, *ended*.

### 3.6 Two people press at the same time

Four rules:

1. **The host decides alone.** It handles requests one by one, in the order they reach it. Each change raises
   `revision` by one and goes to everybody.
2. **A request names what its sender was looking at.** If two people skip song 5, the first skip moves on to song 6.
   The second still says "song 5", so it is answered `late` and nothing happens. The same holds when a song ends just
   before the key press arrives.
3. **A request says what should be, not what should flip.** If two people press pause together, the music is paused,
   not paused and started again.
4. **The host sends the whole playing state, never the difference.** Whoever joins, or joins again, needs nothing
   from before.

After a lost connection a guest cannot know whether its last request arrived. Rules 2 and 3 make it safe to repeat
`skip` and `set_playing`. `add` is not safe to repeat: the guest looks in the new queue first. When a guest is back,
the host closes that guest's old connection and drops what it had not yet read from it.

#### What was checked

[`shared-listening-model.py`](shared-listening-model.py) goes through *every* order of events in a small version:
one host, two guests, three songs, up to two key presses and one lost connection for each guest, in four
combinations of at most three presses in all if a connection can break, or four if none can. It was run on
31 December 2026; the largest case has 104,276 situations.

| | Result |
|---|---|
| All rules | nothing wrong: once all is quiet every guest has the host's state, nobody skips a song they were not looking at, a pause never starts the music, and no guest goes back to an older state |
| Without rule 2 | song 1 ends, and a skip meant for it skips song 2 |
| Without rule 3 | two presses that both meant pause start the music again |
| Without rule 4 | a guest that comes back keeps showing the old song |

It is a search I wrote for this, not TLA+ or Alloy, and it is no proof for more people or songs. It says **nothing**
about time, clocks, sound, `seek`, changes to the queue, `back`, the separate `queue` message, joining with a code,
or a host that leaves. It assumes that rule 1 and TCP's ordering hold. It also *allows* an old pause from a broken
connection to arrive late and still count; closing the old connection is there for that, and is not in the model.

### 3.7 Versions

`protocol` is two numbers, such as `1.0`. A different first number means no session, with a message that says who
must update. A higher second number only adds fields and messages, which older versions pass over.

This will happen often. pulse updates itself when it starts, looks at most once a day, and the new version is there
the next time (`updates.blood`). Two friends can easily be one version apart.

## 4. Clocks and drift

### 4.1 Comparing clocks

Computer clocks are never quite equal, so a guest works out the difference with the host's. It notes when its `ping`
leaves (t1) and when the `pong` arrives (t4). The host adds when it received (t2) and answered (t3). As in
[NTP](https://www.rfc-editor.org/rfc/rfc5905):

    difference = ((t2 - t1) + (t3 - t4)) / 2
    round trip = (t4 - t1) - (t3 - t2)

The difference is off by at most half the round trip, and only that much if all the delay is in one direction. So
measurements with a short round trip are the good ones. A guest sends 8 pings on joining and then one every 5
seconds, and goes by the one with the shortest round trip of the last minute. With a round trip of 40 ms the error
is at most 20 ms.

Both sides use a clock that only runs forward, not the time of day, which can jump. pulse already uses
`std.perf.now_ns`; whether that is such a clock on Windows must be checked. After a laptop has slept, compare anew.

### 4.2 Starting at the same moment

The host does not say "play now" but "play at T". T is far enough ahead for the message to reach everybody and for
their pulse to open the file: 500 ms for a new song or a jump (**assumption**, to be tuned). Pausing takes no wait:
everybody stops at once, and then moves silently to the sample the host names.

A song that follows the last one without a gap needs no message at the moment itself. `next` and `next_at` were
already in the state, and the player runs on as it does now. If the next song has another sample rate, `device.open`
has to open the device anew, which takes a different time everywhere. The host then leaves half a second between them.

On each computer the sound card must start at T. `Player.resume` already shows one way: pause the device, fill the
ring, let go at T. That leaves the time the device takes to start, which differs per computer. Better is to **start
the device early with silence**, see where it is, and put the first sample in at the right place, in the middle of a
block if need be. `Segment.frame` in `player.blood` can already say that a song starts later on the device. The main
loop needs no exact waking then: it only has to be in time to fill the ring.

### 4.3 Drift

A sound card has its own clock. A card that should play 44,100 samples in a second plays slightly more or fewer:
[50 to 100 millionths](https://baudline.com/solutions/sample_rate/index.html) off is common, by older measurements.
At 100 millionths that is 6 ms a minute and 360 ms an hour. Two cards off in opposite directions differ twice as
much: they pass the aim of 100 ms in about 8 minutes. So drift has to be corrected, also in a first version.

**Measuring.** pulse counts blocks that have been played (`Device.poll`), so what it reads is 0 to 20 ms behind the
truth. Looking many times helps: the smallest lag over some seconds is close to the moment a block ended. The first
version compares

    error = (position heard) - (position the state says, at session time now) - (this listener's own delay)

averaged over about 10 seconds. Later, `waveOutGetPosition` can give the position
[in samples](https://learn.microsoft.com/en-us/windows/win32/api/mmeapi/nf-mmeapi-waveoutgetposition). Microsoft
states no accuracy for it, so measure before trusting it.

**Correcting.**

| Error | What to do |
|---|---|
| under 15 ms | nothing: that is within what can be measured |
| 15 to 100 ms | play slightly faster or slower, by leaving out or doubling single samples, spread out: at most 1 in 2,000 |
| more | jump, with a very short fade; also after a computer slept |

[Snapcast](https://github.com/badaix/snapcast) corrects with single samples too. At 1 in 2,000 the pitch changes by
less than a hundredth of a semitone, and 50 ms is made good in 100 seconds. It has to happen where `Player.fill` has
just read from the song, and the position has to count it. `waveOutSetPlaybackRate` is no alternative: "Not all
devices support playback rate changes"
([Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/mmeapi/nf-mmeapi-waveoutsetplaybackrate)).

This breaks a promise in the README, that without ReplayGain songs play exactly as they are in the file. It only
does so in a session, the host's sound card included, and the README must say so.

A correction takes up to 0.4 s to be heard, because the ring is already filled. The controller must allow for that,
or it will correct the same error twice.

### 4.4 Without a stutter

The main loop fills the ring, and must never wait for the network. So:

- One thread of its own does all networking and notes the time the moment a message arrives. This also keeps the
  clocks honest: the main loop may be 33 ms late.
- It passes whole, checked messages to the main loop through a queue of limited length, which the main loop empties
  without waiting. Blood's guide describes threads and channels with `try_recv`.
- While nothing moves, the main loop now sleeps until a key is pressed. In a session it must wake about 10 times a
  second instead. `WSAPoll` [watches sockets only](https://learn.microsoft.com/en-us/windows/win32/api/winsock2/nf-winsock2-wsapoll),
  so it cannot wait for the keyboard and the network together.

## 5. The same song in two libraries

Each listener looks for the entry in their own library:

1. **The same sound.** FLAC files carry an MD5 of the decoded samples. pulse compares it along with rate, channels,
   bits and length. All zeros means [unknown](https://www.rfc-editor.org/rfc/rfc9639.html), and never matches.
   `read_layout` already reads those bytes, into `Layout.info`; `Library` only has to keep 16 bytes for each song.
2. **Alike.** Title and artist are equal apart from case and spaces, and the length differs less than 2 seconds. If
   several fit, the same album wins. Shown with a mark, since it can be another master that starts a little earlier
   or later.
3. **None.**

The first will often fail for the same CD. Rips differ by a few samples at the start or end when the drives were set
up differently, and then the MD5 is wholly different (**assumption**: common). So the second is not a luxury. The MD5
is only used to recognise a song, so that it is a weak hash does no harm: a false one can at most pick another of the
listener's own files.

**When someone lacks a song**, the music goes on for the others. That listener hears silence, sees what they are
missing, and joins in by themselves at the next song they have. The queue shows beforehand who lacks what, thanks to
`have`. This goes for the host too: it can lead a song that it does not have, because the entry says how long it is.

When the queue is empty the host's own order goes on, as now. The host puts the next song in as an entry in time.

## 6. When things go wrong

| What | What happens |
|---|---|
| Someone joins late | They get the whole state, compare clocks, and start in the middle of the song, half a second ahead. `Player.seek` takes whole seconds; this needs one by sample, which `Stream.seek` can do. |
| Connection lost | The guest **plays on** from the state and queue it knows, and tries again after 1, 2, 4, 8 and then every 15 seconds. The screen says so. After 2 minutes it is alone. No answer to a ping for 15 seconds counts as lost. |
| The host stops | `bye ended`. Everybody finishes the song by themselves and then has an ordinary pulse. |
| The host vanishes | As a lost connection. Nobody takes over in the first version. |
| Someone wants out for a moment | `m` mutes only them, and they stay in step. Space pauses *everybody*. |
| A computer cannot keep up | It is behind, jumps, and is back in step. The others never wait. After three jumps in a minute it says so and stops correcting until the next song. |
| A file cannot be read | As a song they lack. |
| The sound device is gone | That guest is `away`; joining in again works as joining late. |
| Versions do not fit | `refused version`, with who must update. |
| Requests keep coming | At most 10 a second for each guest; more is dropped, and a guest that goes on is removed. |

## 7. Security and privacy

### 7.1 What others get to see

| Who | Sees |
|---|---|
| Whoever has the invite code | the host's addresses, and a way in as long as the session lasts |
| The host | each guest's address, name and pulse version; which songs in the queue they have |
| Guests | names of all, everything in the queue, and who lacks a song; not each other's addresses |
| Someone on the network between | everything, unless the network encrypts: see below |

Never sent: file names, folders, the library, or a list of what someone has. But a curious host can put songs in the
queue to learn whether a guest has them. The name is what the person types; pulse does not take it from Windows.

### 7.2 What the constraint on cryptography means

Blood's own site says: "cryptography and TLS are unaudited. do not use them in production"
([blood-lang.org](https://blood-lang.org/)). So pulse must not promise privacy that rests on them.

- **First version: no encryption by pulse, said plainly on the screen.** At home that is the trust one has in the
  home network. Between houses the private network encrypts. Opening a port on the router to the open internet is
  not supported, and the documentation should say why.
- **Who gets in** is decided with the secret. Both sides send an HMAC-SHA-256 of the secret and both nonces, with a
  different word in it for host and guest. The secret itself is never sent. This keeps out people who lack the code.
  It does not stop someone who can change the traffic: they could take over a connection after the proof. If the
  HMAC has a fault, the worst is an unwanted guest who changes the music.
- **Later, over a relay,** use the cryptography that comes with Windows instead of Blood's. WinHTTP speaks
  [WebSocket from Windows 8 on](https://learn.microsoft.com/windows/win32/api/winhttp/nf-winhttp-winhttpwebsocketcompleteupgrade),
  and with an https address Windows does the encryption. pulse already calls Windows in this way for sound. The relay
  itself would still see everything, which has to be said.

### 7.3 Input from others

Everything that arrives is untrusted, also from friends, whose version may have a fault.

- Check the length before making room for it, and that text is UTF-8. A connection that breaks a rule is closed.
- Before the proof: small messages only, 5 seconds, and at most 4 waiting connections.
- Limits: 200 entries, 200 bytes for each text, 8 guests. A full `queue` of 200 entries can pass 65,536 bytes, so it
  is sent in parts that share a revision.
- Numbers have bounds before anything is computed: rate 1 to 1,048,575, channels 1 to 8, a song at most 24 hours, a
  position within the song. A time may be at most a day away.
- All text goes through `clean`, since control characters could take over the terminal.
- A message never holds a path, and nothing from the network is ever used to open a file.

## 8. In steps

**Step 0: measure.** Two Windows computers, one song, a recording of both. How far apart are they after a start at an
agreed time, and after 30 minutes? This decides whether section 4 holds before anything is built on it.

**Step 1: the smallest useful version.** Host and guests on one network or a private one. Invite code, whole state,
play, pause, skip, seek, adding to the queue; both kinds of matching; correcting drift; playing on when the
connection breaks. Without: moving and removing in the queue, `back`, the choice who controls (everybody does), the
list of who lacks what.

**Step 2: comfort.** The rest of the queue, who lacks what, "only the host controls", the delay setting for
Bluetooth, finding sessions on the home network without a code.

**Step 3: without a private network.** A small relay over WebSocket that passes messages on and stores nothing. This
is where pulse gets a server, with its costs and duties.

**Step 4: only if wanted.** Another listener takes over when the host leaves; tighter timing for loudspeakers in one
room, with `waveOutGetPosition` and tuning by ear.

## 9. To find out first

The Blood toolchain was not installed while writing this, so nothing here was compiled. What is said about Blood
comes from its published documentation for 0.0.26, in which Windows is called experimental.

1. Do listening, connecting and threads work on **Windows** in 0.0.26? I found no test results for networking there.
   If not, Winsock can be called as `winmm` is now.
2. Can small messages be sent at once (`TCP_NODELAY`)? Otherwise they may wait. UDP was not found in the
   documentation; it is only needed for hole punching.
3. Is `std.perf.now_ns` a clock that only runs forward?
4. How often does Windows really report a finished block, and how evenly?
5. What does Windows Firewall ask when a host without administrator rights starts?
6. How many songs of two real libraries match by MD5, and how many by tags?
7. Is leaving out or doubling a sample ever audible, on a held piano note for instance?
