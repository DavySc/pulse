# Listening together: the design of a jam

Second draft, 31 December 2026, against pulse 0.4.0. Nothing here is built. **Assumption** marks what was not measured
or looked up; section 10 lists what to find out first.

The first draft let everybody play only their own files. That changed with this wish:

> The experience should be like you're standing next to each other curating a music experience. When you're joined
> into a live jam you have access to the full shared library, but as soon as you leave you lose access to the songs you
> don't have on your own device.

**In short.** In a jam everybody sees one library: the songs of all who are there. Anyone can pick anything. What you
lack is sent to you while it is needed, stays in memory, and is gone when you leave. One pulse, the host, keeps the
order of things and passes the songs on. The first version works at home, or between homes over a private network
such as Tailscale, which also encrypts. Two things need attention before building: whether sending music like this
is allowed (section 7), and the host's upload speed (section 2.2).

## 1. The experience

- **Friends far apart.** Anna starts a jam and sends a code by chat. Bram and Chris paste it into their pulse, and
  Anna lets them in. Their albums appear among hers, each with the name of whose it is. Bram puts on a record that only
  Chris has. A few seconds later all three hear it start. They talk about it on the phone.
- **Same house, different rooms.** The same, over the home network, with nothing to set up.
- **Same room.** With headphones, the same. With loudspeakers, one pulse makes the sound and the others mute theirs
  with `m`; they still browse and pick.
- **Going home.** Chris leaves. His albums go from the list and from the queue. On Chris's own computer everything of
  Anna and Bram is gone, and his own pulse is as it was before the jam.

Out of scope at first: chat and voice, strangers and public rooms, more than 6 people, phones, saving a song from
someone else, a jam that goes on when the host leaves, several computers sounding as one loudspeaker.

## 2. The decisions that shape everything

### 2.1 What is sent? (settled by the wish above)

Songs that a listener lacks are sent to them. Whoever has the very same sound plays their own copy.

| | The original FLAC | A smaller, lossy copy |
|---|---|---|
| Size of a 4-minute song | about 30 MB, at 1 Mbit/s | 4 to 8 MB, at 128 to 256 kbit/s |
| Sound | exactly the owner's | less |
| In pulse now | the decoder is there | neither an encoder nor a decoder |
| All in step | easy: everybody has the same samples | lossy formats add silence at the start, to be corrected |
| Processor | nothing extra | the owner encodes |

1 Mbit/s is meant to be on the safe side: FLAC makes CD sound
[40 to 50% smaller](https://en.wikipedia.org/wiki/FLAC), which comes to 700 to 850 kbit/s, and loud music less so. A 24-bit, 96 kHz file is about three times larger (**assumption**).

**Recommendation: the original FLAC.** The queue is known beforehand, so a slow line can start early. Only add a lossy
form if real use shows that lines are too slow.

### 2.2 Which way do the songs go?

| | How | The host's upload | Against |
|---|---|---|---|
| **Through the host** | owner to host, host to the rest | each song × listeners who lack it | the host's line carries it all |
| Directly | owner to each listener | only the host's own songs | everybody must be reachable by everybody, let others in through their firewall, and show their address |
| In pieces, from all to all | whoever has a piece passes it on | least | much more work; for a handful of people the gain is small |

With four people, three of whom lack a song of 1 Mbit/s:

| Upload speed of the host | One 30 MB song to three listeners | First 5 seconds of a song |
|---|---|---|
| 5 Mbit/s | 144 s | 3 s |
| 10 Mbit/s | 72 s | 1.5 s |
| 20 Mbit/s | 36 s | 0.8 s |
| 50 Mbit/s | 14 s | 0.3 s |

A song of another member first has to reach the host, which adds the owner's upload. An hour of music to three
listeners is about 1.4 GB.

**Recommendation: through the host.** It keeps one connection for each guest, one place that decides who gets what,
and guests need nobody's permission in their own firewall. Its price is that the one with the fastest *upload* should
host, and that 5 Mbit/s allows little more than three listeners. Songs name their sources by member, so direct sending
can come later without changing the rest.

### 2.3 How do people in different homes reach each other?

A home router lets connections out but not in. This is still open, and sending music changes the balance:

| | For | Against |
|---|---|---|
| **A private network**, such as Tailscale or WireGuard | no server to run; **encrypts everything**; songs usually go straight from home to home | each friend installs it once |
| A relay of our own | friends only paste a code | someone pays for **all music twice**: in, and out to each listener, some 2 GB an hour for four people; and that party then passes on other people's music, see section 7 |
| Hole punching | no traffic through a server | still needs a meeting point on the internet, and a relay when it fails, which was [about 30%](https://arxiv.org/abs/2510.27500) in one large measurement of another network |
| A port opened in the router | nothing to install | open to the whole internet, with cryptography that is not ready for that |

When Tailscale finds no direct way it uses its own relays, which
[limit the speed](https://tailscale.com/docs/reference/derp-servers) to be fair to all. That can be too slow for
music. pulse should measure the speed on joining and say so.

**Recommendation: a private network**, more strongly than in the first draft.

### 2.4 Who controls the music?

Everybody: standing next to each other, anyone can reach for the next record. Only the host's pulse *decides* the
order of simultaneous wishes (section 3.6), and nobody notices who that is. The host can also remove someone.

Shared: song, position, playing or paused, the queue. Each their own: volume, mute, ReplayGain. Repeat and shuffle are
off in a jam; when the queue is empty, the album of the last song goes on, if its owner is there.

### 2.5 How tight must it be?

| Scenario | What gives it away | Aim |
|---|---|---|
| Far apart, talking on the phone | laughing at a line before the other hears it | within 100 ms (**assumption**: the call itself is later than that) |
| Same house, or one room with headphones | sound through a door | within 50 ms |
| Loudspeakers in one room | an echo; well before that, a hollow sound | under about 30 ms for no echo, near 1 ms to sound like one |

A second sound within some tens of milliseconds
[melts into the first](https://en.wikipedia.org/wiki/Precedence_effect), but still colours it. pulse knows its
position to 20 ms, and it cannot see what comes after Windows: Bluetooth headphones were measured at
[113 to 241 ms](https://www.rtings.com/headphones/learn/research/latency) of extra delay.

**Recommendation: aim for 100 ms, expect better, and promise nothing for several loudspeakers in one room.** Give each
listener a setting "my sound is late by … ms".

## 3. The protocol

### 3.1 Roles

- **Host**: the pulse that started the jam. It keeps the one true state, and its computer's clock is *jam time*. It
  also listens, and follows its own state like everybody else.
- **Guest**: keeps a copy of the state, plays from it, and asks for changes. It acts when the new state comes back,
  not on its own key press; the screen shows at once that the key was seen.
- **Owner** of a song: any member, host or guest, who has the file. A song can have several.

### 3.2 Starting and joining

1. `pulse --jam` (or a key) says how many songs will be shared, opens a port and shows an invite code: a version, one to
   three addresses with the port, and a random secret of 80 bits. That is about 29 characters for one address.
2. The guest runs `pulse --join CODE`. It too first sees how many of *its* songs will be shared.
3. Both prove that they know the secret without sending it (section 8.2).
4. **The host sees the name and lets them in with a key.** A leaked code alone does not open anybody's library.
5. The host sends the whole state. The guest compares clocks for about a second. The libraries follow in the background.

Someone who joins in the middle of a song starts when enough of it has arrived. Nobody waits for them; they count from
the next song on.

### 3.3 How messages look

Each guest has **two TCP connections** to the host: one for messages, one for songs. TCP delivers in order, so on one
connection a pause would wait behind megabytes of music, and the clock would be measured wrongly.

A message is a length of 4 bytes (little-endian, at most 65,536), then UTF-8 text: the name on the first line, and a
line for each field, `name value`. pulse keeps its session in the same way (`session.blood`). Lines are readable when
something is wrong, and unknown ones are easy to pass over. JSON would need a full and careful reader for untrusted
input; a binary form saves little, since the music is what takes room.

On the song connection each piece has a fixed head (song number, 4 bytes; place in the song, 8; length, 4) and at most
65,536 bytes of sound.

### 3.4 Messages

Times are whole microseconds of jam time, unless noted. Positions are samples.

| Message | From | Fields | Meaning |
|---|---|---|---|
| `hello` | guest | `protocol`, `pulse` (version), `name`, `nonce` | who I am and what I speak |
| `challenge` | host | `protocol`, `pulse`, `jam`, `nonce`, `proof` | the host's proof |
| `prove` | guest | `proof`, `member` (if joining again) | the guest's proof |
| `welcome` | host | `member`, `ticket` (for the song connection) | you are in; `state`, `queue` and `people` follow |
| `refused` | host | `reason` (`version`, `code`, `full`, `declined`), `protocol` | no, and why |
| `ping`, `pong` | guest, host | `sent`; `sent`, `received`, `answered` | section 4.1 |
| `share` | guest | `part`, `last`, then albums and songs | my library, in parts |
| `library` | host | the same, with song numbers and owners | what has been added |
| `people` | host | for each: `member`, `name`, `status` (`here`, `loading`, `lost`), `upload` | who is there; a member gone means their songs are gone |
| `state` | host | `revision`, `playing`, `current` (entry), `sample`, `at` (or `waiting` with members), `next`, `next_at` | all there is to know in order to play |
| `queue` | host | `revision`, then entries | what comes later; sent when it changes |
| `want` | either | `song`, `from`, `until` | please send me this part |
| `stop` | either | `song` | no longer needed |
| `ready` | guest | `entry` | I have enough of *this entry* to start |
| `ask` | guest | `number`, `what`, and its fields (below) | please change something |
| `answer` | host | `number`, `result` (`done`, `late`, `gone`, `full`) | what came of it |
| `bye` | both | `reason` (`left`, `ended`, `removed`) | on purpose, not a lost connection |

`state` means: *at jam time `at`, sample `sample` of `current` is heard; from there it goes on at normal speed, or
stands still if not playing.* If it says `waiting`, the song has not started and has no `at` yet.

A **song** has a number for the length of the jam. An **entry** is a song in the queue, and has a number of its own,
since a song can be in the queue twice. Neither number is used again.

What one can **ask**: `skip` (`entry`: "I am done with *this* song"), `back` (`entry`), `seek` (`entry`, `sample`),
`set_playing` (`playing`), `play` (`song`: now), `add` (`song`, `before`), `remove` and `move` (`entry`, `before`).

### 3.5 States

```mermaid
stateDiagram-v2
    [*] --> Connecting: join with a code
    Connecting --> [*]: refused
    Connecting --> Comparing: let in
    Comparing --> InTheJam: clock known
    InTheJam --> Lost: connection lost
    Lost --> Comparing: back within 30 seconds
    Lost --> Leaving: 30 seconds without
    InTheJam --> Leaving: I leave, the host ends it, or I am removed
    Leaving --> [*]: borrowed songs dropped, own session back
```

And for the song that is on, decided by the host:

```mermaid
stateDiagram-v2
    [*] --> Waiting: its turn
    Waiting --> Playing: everybody ready, or waited long enough
    Waiting --> [*]: skipped, or its owner left
    Playing --> [*]: ended or skipped
```

Paused is not a third state here. `playing` says what people want, and holds while waiting too: a song that becomes
ready while paused stays silent.

### 3.6 Two people press at the same time

1. **The host decides alone**, one request at a time, in the order they reach it. Each change raises `revision` and
   goes to everybody.
2. **A request names what its sender was looking at.** If two people skip song 5, the second is answered `late`, and
   song 6 is safe.
3. **A request says what should be, not what should flip.** Two people pressing pause together pause the music.
4. **The host sends the whole playing state, never the difference.** Whoever joins again needs nothing from before.

After a lost connection it is safe to repeat `skip` and `set_playing`. For `add`, the guest looks in the new queue
first. When a guest is back, the host closes its old connection and drops what it had not read from it.

### 3.7 Waiting for a song, and people who leave

5. **"Ready" names the entry.** A late "ready" for the song that was just skipped must not count for the next one.
6. **Waiting has an end.** After 8 seconds the song starts with those who have it. The others join in when they can.
7. **When someone leaves, the host looks again at once** whether the song can start, also when no guest is left.
8. **A song goes with its owner**, unless someone else who is there has it too. The song that is *on* is played to its
   end, if the host has all of it. Those in the queue go, even if they were already sent.
9. **What arrives after leaving is thrown away.** A piece can be on its way at the very moment of leaving.

### 3.8 What was checked

Two small programs go through *every* order of events in a small version of these rules. Both were run on 31 December
2026, and take about half a minute together.

| | [`shared-listening-model.py`](shared-listening-model.py) | [`shared-jam-model.py`](shared-jam-model.py) |
|---|---|---|
| About | rules 1 to 4 | rules 5 to 9 |
| In it | host, two guests, three songs, two key presses and one lost connection at most for each guest | host, two guests, three songs with owners; guests skip, get stuck and leave |
| With all rules | once all is quiet everybody has the host's state; nobody skips a song they were not looking at; a pause never starts the music | the music never hangs; no song starts too early, or after its owner left; whoever left has only their own songs |
| Without one | rule 2: a skip meant for song 1 skips song 2. Rule 3: two pauses start the music. Rule 4: a guest that is back shows the old song | rule 5: a song starts before everybody has it. Rules 6, 7 and 8: the music hangs. Rule 9: a borrowed song stays behind |

The second program found a fault in my first version of rule 7: when the last guest left, the host kept waiting for
an answer that nobody could give any more.

They are searches I wrote for this, not TLA+ or Alloy, and no proof for more people or songs. They say **nothing**
about clocks, sound, speed, songs that have partly arrived, `seek`, `play`, `back`, adding to and changing the queue,
songs with two owners, joining, a connection that comes back within 30 seconds *while songs are being sent*, or a host that leaves.
Each looks at its own rules; the two were not checked together.

### 3.9 Versions

`protocol` is two numbers, such as `1.0`. A different first number means no jam, with a message that says who must
update. A higher second number only adds fields and messages, which older versions pass over. This will happen often:
pulse updates itself when it starts, at most once a day, so two friends can easily be one version apart.

## 4. Clocks and drift

### 4.1 Comparing clocks

A guest works out the difference between its clock and the host's. It notes when its `ping` leaves (t1) and when the
`pong` arrives (t4). The host adds when it received (t2) and answered (t3). As in
[NTP](https://www.rfc-editor.org/rfc/rfc5905):

    difference = ((t2 - t1) + (t3 - t4)) / 2
    round trip = (t4 - t1) - (t3 - t2)

The difference is off by at most half the round trip, so short round trips are the good measurements. A guest sends 8
pings on joining, then one every 5 seconds, and goes by the shortest round trip of the last minute. Sending songs
makes round trips longer, because routers let packets queue. That is one more reason to go by the shortest, and never
to fill the line completely (section 5.3).

Both sides use a clock that only runs forward, not the time of day, which can jump. pulse already uses
`std.perf.now_ns`; whether that is such a clock on Windows must be checked. After a laptop has slept, compare anew.

### 4.2 Starting at the same moment

The host does not say "play now" but "play at T", 500 ms ahead (**assumption**, to be tuned). Pausing takes no wait:
everybody stops at once and then moves silently to the sample the host names. A song that follows without a gap needs
no message at the moment itself, because `next` and `next_at` were already in the state. If the next song has another
sample rate, `device.open` takes a different time on each computer, so the host leaves half a second between them.

On each computer the sound card must start at T. Pausing the device, filling the ring and letting go at T works, as
`Player.resume` nearly does, but leaves the time the device takes to start. Better is to **start the device early with
silence**, see where it is, and put the first sample in at the right place. `Segment.frame` in `player.blood` can
already say that a song starts later on the device.

### 4.3 Drift

A sound card has its own clock, [50 to 100 millionths](https://baudline.com/solutions/sample_rate/index.html) off by
older measurements. At 100 millionths that is 6 ms a minute. Two cards off in opposite directions are 100 ms apart
after about 8 minutes, so drift has to be corrected, also in a first version.

**Measuring.** pulse counts blocks that have been played (`Device.poll`), so what it reads is 0 to 20 ms behind the
truth. The smallest lag over some seconds is close to the moment a block ended. Compare the position heard with the
position the state says, less this listener's own delay, over about 10 seconds. Later, `waveOutGetPosition` can give
the position [in samples](https://learn.microsoft.com/en-us/windows/win32/api/mmeapi/nf-mmeapi-waveoutgetposition);
Microsoft states no accuracy for it.

| Error | What to do |
|---|---|
| under 15 ms | nothing: that is within what can be measured |
| 15 to 100 ms | play slightly faster or slower, by leaving out or doubling single samples, at most 1 in 2,000 |
| more | jump, with a very short fade |

[Snapcast](https://github.com/badaix/snapcast) corrects with single samples too. At 1 in 2,000 the pitch changes by
less than a hundredth of a semitone, and 50 ms is made good in 100 seconds. It belongs in `Player.fill`, and the
position has to count it. A correction takes up to 0.4 s to be heard, because the ring is already filled; the
controller must allow for that. This breaks the README's promise that songs play exactly as they are in the file, but
only in a jam, and the README must say so.

### 4.4 Without a stutter

- Networking runs on a thread of its own, which notes the time the moment a message arrives. The main loop, which fills
  the ring, never waits for it. Blood's guide describes threads, and channels with `try_recv`.
- Sending files is reading files: that is the network thread's work too, never the main loop's.
- While nothing moves, the main loop now sleeps until a key is pressed. In a jam it must wake about 10 times a second.
  `WSAPoll` [watches sockets only](https://learn.microsoft.com/en-us/windows/win32/api/winsock2/nf-winsock2-wsapoll),
  so it cannot wait for the keyboard and the network together.

## 5. The shared library and the songs

### 5.1 One list out of many

Each guest sends its list to the host in the background, album by album: title, artist, year, format, and for each
song its title, number, length, size, ReplayGain values and fingerprint. The host gives every song a number and passes
the list on.

- **Size.** 10,000 songs take about 0.9 MB (counted on a made-up list with ordinary lengths). With four people of
  10,000 songs each, the host sends about 11 MB, less than one song. So the whole list is sent, and searching it stays
  instant; asking others for each search would be slower and more work.
- **The same song twice.** FLAC files carry an MD5 of the decoded sound, which `read_layout` already reads into
  `Layout.info`. The same MD5, rate, channels, bits and length is one song with several owners, and each owner plays
  their own copy. All zeros means [unknown](https://www.rfc-editor.org/rfc/rfc9639.html) and is never taken as equal.
- **Nearly the same.** Two rips of one CD often differ by a few samples, and then the MD5 is wholly different
  (**assumption**: common). They stay two songs. The list shows albums with the same artist and title under each other,
  each with its owner. If a song is wanted, everybody gets that one, so all hear the same samples.
- **Whose it is** stands next to each album. Search works on the whole list, and one key shows only my own.
- **Coming and going.** Albums appear when someone joins. When someone leaves, their name goes from every song, and
  songs without an owner go from the list and the queue. This happens at once on every screen, with one line that says
  why. Borrowed names live in a text pool of their own, so that they can be thrown away as a whole.

**What this reveals.** Everybody in the jam sees the artists, titles and albums of everybody else, which says a good
deal about a person. That is the wish, but it must not come as a surprise. So before going live pulse says "3,412
songs will be visible to everyone in this jam". **Keeping things out:** the first version shares only the folder given
with `--share`, or else the whole library; later, a key on an album keeps it out for good. File names, folders,
comments and other tags are never sent.

### 5.2 What is sent of a song

Not the file itself. Tags can hold things nobody meant to share, such as a buyer's name. The owner sends a small new
FLAC file: the mark `fLaC`, STREAMINFO, and the frames as they are. Everything else pulse shows is in the list already.
The cover is sent as the 64 by 64 pixels that `cover.blood` keeps, so that nobody has to decode a picture from
someone else. The waveform is computed at the listener.

pulse reads songs from files now, and this needs work in three places:

- `Stream` opens a path and reads with `Fs.read_at`. It must also be able to read from memory.
- `Stream` takes missing bytes for the end of the song. It must learn "not here *yet*", or a slow line would make the
  player go on to the next song.
- `Library.path` is used for playing, the waveform and the session. A borrowed song has no path.

### 5.3 Sending ahead

The listener asks for pieces with `want`, so it is never sent more than it can take. The order is: the song that
plays, then the next, then the one after. At most two pieces of 64 KB are on their way to each guest, which keeps the
line free enough for messages. The host asks the owner in the same way, and passes pieces on as they come in.

- **As planned.** At 10 Mbit/s, the next song is there well before it is needed. Songs follow each other without a gap,
  as they do now.
- **A skip to a song that has not been sent.** All that was on its way stops. The host asks the owner, everybody fills
  up with the first 5 seconds, says `ready`, and it starts half a second later. That is some 2 to 4 seconds with
  10 Mbit/s everywhere (**assumption**, computed and not measured). Meanwhile the screen says "getting it from Chris…".
- **Someone is slow.** `ready` means: 5 seconds are here, *and* they come in faster than they are played. The host
  waits 8 seconds at most, and shows for whom.
- **A song runs dry in the middle.** That listener hears silence, and joins in again at the right place once there are
  5 seconds. The others go on. If it happens to the host's own supply, everybody waits.
- **A jump forward** past what has arrived waits in the same way. Finding a place in a part that is not there is left
  for later.

If the measured speed cannot carry the music, pulse says so on joining, before anybody is disappointed.

### 5.4 Memory

The song that plays and the next two, about 90 MB, with a limit of 256 MB. What has been played goes first. A mix of
an hour does not fit whole, and is kept in part. This breaks "a song is never loaded" in the README, in a jam only.

## 6. Leaving, and when things go wrong

### 6.1 Losing access

On leaving, whatever the way:

1. Both connections close, and what still arrives is thrown away (rule 9).
2. The borrowed songs in memory are overwritten and given back.
3. A borrowed song that plays stops at once.
4. Borrowed songs go from the list, the queue and the selection.
5. The player goes back to where it was before the jam, paused.

**Never on disk.** Borrowed sound is never written to a file. Nor are borrowed names: `session.txt` keeps the paths of
the queue and the song, so during a jam pulse **does not save the session at all**. What is there is the session from
before, which makes step 5 easy, and right after a crash too.

What pulse does not control: Windows can move memory to the page file, writes all of it to disk when the computer
hibernates, and may keep a report of a crash.
[`VirtualLock`](https://learn.microsoft.com/windows/win32/api/memoryapi/nf-memoryapi-virtuallock) keeps memory out of
the page file, within limits. I did not find that it helps against hibernation. Worth doing later, not at first.

**What this is worth.** It is how *pulse* behaves, not a lock. pulse is open for anyone to read and change, and
whoever plays a song can record it. A changed pulse can keep everything it receives. That can only be prevented among
people you do not trust by not sending, and this design is for friends. The screen and the README should not promise
more than "pulse does not keep it".

### 6.2 When the owner of a song leaves

| The song is | What happens |
|---|---|
| on, and the host has all of it | played to its end, then gone |
| on, but not wholly here | everybody goes on to the next song |
| in the queue | goes from the queue, also when already sent |
| also owned by someone who is there | stays |

Strictly, the song that is on should stop too. Cutting off the music for everybody because one person goes to bed
seems worse than the few minutes it lasts. This is a choice, see the end of section 9.

### 6.3 Everything else

| What | What happens |
|---|---|
| Connection lost for a moment | What is in memory **plays on for 30 seconds** at most while pulse tries again. Back in time: nothing was lost. Otherwise it counts as leaving. The host keeps the songs of someone who is lost in the list for those 30 seconds, in grey. |
| The host stops or vanishes | The jam is over: for everybody it is as leaving. |
| pulse crashes | Memory is gone with it. The next start is as before the jam. |
| Someone wants out for a moment | `m` mutes only them. Space pauses *everybody*. |
| A computer cannot keep up | It jumps, and is back in step. After three jumps in a minute it says so and stops correcting until the next song. |
| The owner cannot read the file | `gone`: the song leaves the queue, with a line that says so. |
| Versions do not fit | `refused version`, with who must update. |
| The computer sleeps | As a lost connection. |

## 7. Is this allowed?

This is now the central question, and I cannot answer it. What follows are the texts I could read, with no conclusion.
I am not a lawyer. **Ask one before publishing this**, the more so since the repository is public now and anybody can
use what is in it.

**Known, from the texts themselves**

- EU, [Directive 2001/29](https://www.legislation.gov.uk/eudr/2001/29) (read in the British copy). Makers have the
  "exclusive right to authorise or prohibit direct or indirect, temporary or permanent reproduction by any means and in
  any form" (article 2). So a copy in memory is a copy too.
- The same directive gives them the right over "any communication to the public of their works, by wire or wireless
  means" (article 3(1)), and gives record companies a right over making recordings available (article 3(2)).
- It exempts some copies that are "transient or incidental" and part of a technical process (article 5(1)), and lets
  countries allow copies "made by a natural person for private use", if the makers get "fair compensation"
  (article 5(2)(b)). Countries differ in what they did with that.
- About "the public": in the case Mircom, on sharing pieces of files with BitTorrent, the EU's Court is reported to
  have found making available to the public, "aimed at an indeterminate number of potential recipients" and involving
  "a fairly large number of people"
  ([summary by a law firm](https://www.wiggin.co.uk/insight/court-of-justice-of-european-union-rules-on-copyright-infringement-in-peer-to-peer-networks-case);
  I did not read the judgment).
- United States, [17 U.S.C. § 101](https://www.law.cornell.edu/uscode/text/17/101): to perform "publicly" includes a
  place where there is "a substantial number of persons outside of a normal circle of a family and its social
  acquaintances", and also to transmit a performance "to the public".
  [§ 106](https://www.law.cornell.edu/uscode/text/17/106) gives a separate right over performing sound recordings
  "publicly by means of a digital audio transmission".

**Not known**

- Whether a few invited friends are "the public", and where that ends: 3 people, 6, 20?
- Whether the copy in a friend's memory falls under the exception for transient copies, or that for private use, when
  the file belongs to someone else.
- Whether it matters that songs can be picked on demand from each other's whole library, rather than one person
  playing music that the others hear.
- What a maker of such a program answers for.
- What the terms of shops say where people bought their files.

**What the design does with it**, as care and not as an answer: small groups, invited one by one and let in by hand; no
public rooms and no finding strangers; nothing stored; no server of ours in between; access that ends on leaving. None
of this makes something allowed that is not.

## 8. Security and privacy

### 8.1 What others get to see

| Who | Sees |
|---|---|
| Whoever has the invite code | the host's addresses; and can knock, as long as the jam lasts |
| Members | all names, everybody's shared list, whose each song is, and who picked it; borrowed songs, while there |
| The host | also the address and pulse version of each guest |
| Someone on the network between | **everything, the music and the lists too**, unless the network encrypts |

Never sent: file names, folders, other tags, the full-size cover, what someone kept out, or what they play outside a
jam. The name is what the person types; pulse does not take it from Windows.

### 8.2 Encryption and who gets in

Blood's own site says: "cryptography and TLS are unaudited. do not use them in production"
([blood-lang.org](https://blood-lang.org/)). With only skips and pauses on the line that mattered little. Now there
are libraries and music on it.

- **pulse only takes part on networks that are private.** The host accepts connections only from addresses of home
  networks (10.x, 172.16 to 172.31, 192.168.x) and of the private network (Tailscale uses 100.64 to 100.127; to be
  checked, and IPv6 likewise). Someone who opens a port in their router still gets no jam with the open internet. This
  is a limit in the program, not a line in a manual.
- **Between homes the private network encrypts.** At home nothing does. On your own Wi-Fi that is the trust you have in
  who is on it. On that of a hotel, a school or an office it is not good enough, and pulse should say so when it
  starts a jam.
- **Who gets in** takes three things: reach, the secret, and the host's yes. Both sides send an HMAC-SHA-256 of the
  secret and both nonces, with a different word in it for host and guest. The song connection needs the ticket from
  `welcome`. This keeps out people without the code. It does not stop someone who can change the traffic, who could
  take over a connection after the proof; against that only encryption helps.
- **Later**, encryption by pulse itself with what Windows has, not Blood's. Windows' own TLS is the obvious choice. How
  two computers without a certificate should trust each other through the invite code has to be worked out, and looked
  at by someone who does this for a living. Do not put one together from loose parts.

### 8.3 Input from others

Friends too can have a version with a fault, or a broken file.

- **The FLAC decoder now gets data from others.** That is the largest new risk. Before the first release it must be
  fed many damaged and made-up files, to see that it never crashes, hangs or takes all memory. Whether it can do harm
  beyond that depends on Blood, and I did not look into it.
- STREAMINFO and the size must be those of the list. Limits: 1 GB for a song, 8 channels, 24 hours, 655,350 Hz.
- Check each length before making room for it, and that text is UTF-8. A connection that breaks a rule is closed.
- Before the host's yes: small messages only, and at most 4 waiting connections.
- Limits: 6 members, 100,000 songs each, 200 entries, 200 bytes for each text, 10 requests a second.
- A guest can only ask for songs that are in the shared list, by number. **No message holds a path**, and a number that
  is not shared gets no answer. Otherwise a jam would be a way to read files.
- All text goes through `clean`, since control characters could take over the terminal.

## 9. In steps

**Step 0: find out.** Three things can stop this, so they come before any building:

1. The question of section 7, put to someone who knows.
2. Does Blood's networking work on Windows, with threads, at 10 Mbit/s and more, without a stutter in the music?
3. Two computers and one song: how far apart are they after a start at an agreed time, and after 30 minutes?

**Step 1: the smallest useful version.** Two or three people on a home or private network. Invite code and the host's
yes. The whole shared list with owners, or one folder with `--share`. Pick, add, skip, pause. The FLAC through the host,
the current and the next song ahead, waiting until all are ready. Correcting drift. Everything dropped on leaving, and
no session saved. Without: jumping within a song, changing the queue's order, covers, coming back after a lost
connection (that is leaving, and then joining again).

One could start smaller, with only one's own files as in the first draft. It would test clocks and control without
section 7. But it is not what is wanted, so I see it as a test build on the way and not as a version for others.

**Step 2: comfort.** Coming back within 30 seconds, jumping, the order of the queue, covers, keeping albums out,
the delay setting for Bluetooth, finding jams on the home network, 6 people.

**Step 3: when the host's line is too slow.** Directly from the owner to each listener, or a lossy form.

**Step 4: only if wanted.** The jam goes on when the host leaves; encryption by pulse itself; easier joining between
homes; tighter timing for loudspeakers.

**Choices that are open:** how homes connect (2.3), whether the song that is on may finish when its owner leaves
(6.2), whether everything is shared unless kept out, or nothing unless chosen (5.1).

## 10. To find out first

The Blood toolchain was not installed while writing this, so nothing here was compiled. What is said about Blood
comes from its published documentation for 0.0.26, in which Windows is called experimental.

1. Do listening, connecting and threads work on **Windows** in 0.0.26, and how fast? I found no test results for
   networking there. If not, Winsock can be called as `winmm` is now.
2. Can small messages be sent at once (`TCP_NODELAY`)? Otherwise they may wait.
3. Is `std.perf.now_ns` a clock that only runs forward?
4. How often does Windows really report a finished block, and how evenly?
5. What does Windows Firewall ask of a host without administrator rights?
   [Older Microsoft documentation](https://technet.microsoft.com/library/cc766312.aspx) says that an exception takes an
   administrator, and pulse installs without one.
6. What upload speed do the friends have for whom this is meant?
7. How many songs of two real libraries have the same MD5?
8. Is leaving out or doubling a sample ever audible, on a held piano note for instance?
9. How large are real FLAC files, and lists of real libraries?
