# Listening together: the design of a jam

Seventh draft, 31 December 2026. A first version, for the home network and over a server of one's own, is built on the
branch `claude/eager-pascal-qe1nsg`, and not in a release; section 9.1 says where it differs from what is written
here. **Measured** marks what a first trial on Windows showed, with imitated sound cards (section 4.5). **Assumption**
marks what was not measured or looked up; section 10 lists what to find out.

The first draft let everybody play only their own files. That changed with this wish:

> The experience should be like you're standing next to each other curating a music experience. When you're joined
> into a live jam you have access to the full shared library, but as soon as you leave you lose access to the songs you
> don't have on your own device.

**In short.** In a jam everybody sees one library: the songs of all who are there. Anyone can pick anything. What you
lack is sent to you while it is needed, stays in memory, and is gone when you leave. One pulse, the host, keeps the
order of things and passes the songs on. It works at home, and between homes over a private network such as Tailscale,
which friends install themselves and which also encrypts. The newest wish is to go through a server of one's own
instead, so that a jam also works on a work laptop (sections 2.3 and 3.10). That is built too, on the same branch, and
not yet tried on a real server or a work laptop.

**Only music that pulse can see can be reached** (section 8.3). pulse can promise that for itself, but not for the
private network: Tailscale's standard rules let a friend knock on *every* door of a shared computer. The host has to
change one rule, once (section 8.4). Before building, two more things need attention: whether sending music like this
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

1 Mbit/s is meant to be on the safe side: FLAC makes CD sound [40 to 50% smaller](https://en.wikipedia.org/wiki/FLAC),
which comes to 700 to 850 kbit/s, and loud music less so. A 24-bit, 96 kHz file is about three times larger
(**assumption**).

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

**First version: through the host. Later: directly where the network allows it, without anybody having to choose.**
Direct sending was wished for, not required, and going through the host is needed in any case, because in the setup
that is safest and simplest guests cannot reach each other (section 2.3). It also keeps one place that decides who gets
what. Its price is that the one with the fastest *upload* should host, and that 5 Mbit/s allows little more than three
listeners.

Direct sending then comes on top (step 4). The host tells a listener where the owner is and gives both a ticket for
that one pair. If there is no connection within 2 seconds, the song comes through the host as before, and pulse
remembers that for the rest of the jam. It has a price: members then see each other's address, and each owner must let
others in, in Windows Firewall and in the private network. The rules of section 3 stay the same, since they are about
who *has* a song and not how it came.

### 2.3 How do people in different homes reach each other?

A home router lets connections out but not in. At home pulse connects directly; that stays. Between homes there are two
ways. The first was settled earlier, since the friends do not mind installing an app. The second is a later wish:

> Would it be possible to use my vps for the jam instead of tailnet? It would be amazing if the jam feature could work
> on my work laptop.

Yes, it is possible. A VPS is a rented computer that is always reachable. Everybody, the host too, connects *outward*
to it, as to any website, and a small program there, the relay, ties the connections together.

| | A private network (Tailscale) | **A relay on one's own server** |
|---|---|---|
| Friends need | an app and an account | only pulse and a code |
| On a work laptop | often not allowed: it needs an app that changes the network | only an ordinary web connection; the company can still block it |
| What others on the network can reach | every port, until the host sets a rule (section 8.4) | nothing: nobody's computer accepts connections |
| Has to be made | nothing; the home version works over it as it is, as far as known | nothing any more; it has to be set up on the server |
| Someone has to | set one rule, once | keep a server up and up to date |
| Traffic on the server | none | all music, twice: about 2.7 GB an hour for four people |
| Upload of the host | three times the song for three listeners | the same |
| Who passes the music on | nobody | the owner of the server; see section 7 |

The traffic is 1 Mbit/s of FLAC for each of three listeners, in and out again. The relay cannot send one copy to all,
because each guest has a line of their own that only the guest and the host can read (section 3.10).

**Recommendation: the relay as the way between homes, with the private network as the other way.** For the work laptop
the relay has by far the best chance, though no certainty. It also takes away the weakest spot of Tailscale here, a
computer that is open wider than meant. It was built at the user's request. Still to be tried first: two real
computers at home, since a relay adds nothing to whether the music is in step, and whether the work laptop allows it
at all (section 8.6).

#### The private network

Friends each have their own Tailscale account. There are two ways to bring them together, and they differ in who can
reach whom:

| | **The host shares one computer** | Everybody in one network |
|---|---|---|
| How | the host [shares](https://tailscale.com/docs/features/sharing) the computer that pulse runs on, by a link | the host [invites](https://tailscale.com/docs/features/sharing/how-to/invite-any-user) each friend into their own network |
| Friends reach | "only the shared machine in your tailnet, and nothing else" | each other's computers, and all others of the host, by [the standard rule](https://tailscale.com/docs/reference/examples/acls) |
| Host reaches friends | no: a shared machine "cannot start connections" | yes |
| Guests reach each other | no, as I read the first line; not said in so many words | yes |
| Songs directly from owner to listener | only if those two also share with each other | yes |
| Free plan | sharing is in all plans | [6 people](https://tailscale.com/docs/account/manage-plans/free-plans-discounts) in one network |
| Who is in charge | each of their own computers | the host, also of the rules for the friends' computers |

**Recommendation: the host shares one computer.** Nothing of the *guests* can be reached at all, only the host has
something to set up, and nobody hands their computer to another's rules. pulse fits this: guests always connect to
the host, never the other way. The one-network way is for a fixed group that wants direct sending later.

A link can be used once and [expires in 30 days](https://tailscale.com/docs/features/sharing) if unused. Sharing stays
until the host takes it back, so it is done once for each friend, not for each jam.

When Tailscale finds no direct way it uses its own relays, still encrypted, which
[limit the speed](https://tailscale.com/docs/reference/derp-servers) to be fair to all. That can be too slow for
music. `tailscale status` [shows](https://tailscale.com/docs/reference/connection-types) "direct" or "relay"; pulse
measures the speed on joining and says so if it is too low.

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
[melts into the first](https://en.wikipedia.org/wiki/Precedence_effect), but still colours it. pulse sees
its position only in steps of 20 ms, and it cannot see what comes after Windows: Bluetooth headphones were measured at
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

1. `pulse --jam` (or a key) says how many songs will be shared, opens port 7857 and shows an invite code: a version,
   one to three addresses, and a random secret of 80 bits. That is about 25 characters for one address.
2. The guest runs `pulse --join CODE`. It too first sees how many of *its* songs will be shared.
3. Both prove that they know the secret without sending it (section 8.2).
4. **The host sees the name and lets them in with a key.** A leaked code alone does not open anybody's library.
5. The host sends the whole state. The guest compares clocks for about a second. The libraries follow in the background.

Someone who joins in the middle of a song starts when enough of it has arrived. Nobody waits for them; they count from
the next song on.

**One fixed port, TCP 7857.** A rule in the private network has to name the port, and with a random one it would have to
allow all of them. The number is [not assigned](https://www.iana.org/assignments/service-names-port-numbers/) to
anything. That others can guess it matters little: a port is not a secret, and the secret and the host's yes keep
people out. If another program has the port, pulse says so and does not quietly take another. Only the host opens it,
and only while the jam lasts.

### 3.3 How messages look

Each guest has **two TCP connections** to the host: one for messages, one for songs. TCP delivers in order, so on one
connection a pause would wait behind megabytes of music, and the clock would be measured wrongly.

A message is a length of 4 bytes (little-endian, at most 65,536), then UTF-8 text: the name on the first line, and a
line for each field, `name value`. pulse keeps its session in the same way (`session.blood`). Lines are readable when
something is wrong, and unknown ones are easy to pass over. JSON would need a full and careful reader for untrusted
input; a binary form saves little, since the music is what takes room.

On the song connection each piece has a fixed head (song, 8 bytes; place in the song, 8; length, 4) and at most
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
| `library` | host | the same, with owners | what has been added |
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

A **song** is known by 16 random hexadecimal digits, which its owner makes up anew for every jam. They say nothing about
the file, and one from an earlier jam fits nothing; with plain counting it would fit some *other* song. An **entry** is
a song in the queue. It has a number of its own from the host, never used again, since a song can be in the queue twice.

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
first. `ready` *must* be said again (rule 11). When a guest is back, the host closes its old connection and drops what
it had not read from it.

### 3.7 Waiting for a song, and people who leave

5. **"Ready" names the entry.** A late "ready" for the song that was just skipped must not count for the next one.
6. **Waiting has an end.** Then the song starts for those who have it, and the others join in when they can. When that
   end comes is below.
7. **If the host does not have the song by then, it is passed over.** It cannot send what it does not have, so the
   song would start for nobody, or for its owner alone. The screen says so: "could not get this from Chris".
8. **A song goes with its owner**, unless someone else who is there has it too. A song that has *started* is played to
   its end, if the host has all of it. One that is still waited for goes, and so do those in the queue, even if they
   were already sent.
9. **What is not needed any more is thrown away when it arrives**: after leaving, and also when the song has gone from
   the queue. Songs and messages travel on two connections with no order between them, so a song can come in after the
   message that it was skipped.
10. **Nobody waits for someone who is lost.** Whoever loses the connection keeps their place for 30 seconds, and their
   songs stay in the queue, but the music does not wait for them.
11. **Whoever comes back says `ready` again.** The first time may have been lost with the connection. Otherwise
   everybody waits for something that was already said.
12. **The host looks again at once** whether the song can start, each time somebody leaves *or gets lost*, also when
   no guest is left.
13. **Whoever the host has given up on has no say.** After the 30 seconds their messages are refused. They can join
   anew.

**When does waiting end?** A plain clock of 8 seconds would, with rule 7, throw out a song that is merely slow to reach
the host. So there are two clocks, and what they do differs:

| The host | Waiting ends | Then |
|---|---|---|
| has enough to start | 8 seconds after it had enough | it starts, without those who are not ready |
| does not have enough yet | when nothing of the song has come in for 8 seconds, or after 60 seconds in all | it is passed over |

While bytes keep coming, everybody waits, and sees "from Chris, about 20 seconds". Anyone who has had enough can skip.
If another member has the same song, the host asks them before it gives up. The lengths of time are an **assumption**,
to be tuned.

### 3.8 What was checked

The rules are written down twice in a form that a program can search through, on the branch
`claude/eager-pascal-qe1nsg`. Another session made both; its
[README](https://github.com/DavySc/pulse/blob/8d68b40/spec/README.md) has the details.

| | [`spec/Jam.tla`](https://github.com/DavySc/pulse/blob/8d68b40/spec/Jam.tla) | [`jam_rules.blood`](https://github.com/DavySc/pulse/blob/8d68b40/jam_rules.blood) |
|---|---|---|
| Checks | the design | the code that is to decide in a jam; the player does not use it yet |
| With | TLA+ and its checker TLC | Blood's `verify` package |
| Reported there | nine situations hold; each of 11 rules left out goes wrong | the same nine hold; nine planted mistakes are found |
| Confirmed | I ran it again: all nine hold, and all 11 go wrong when left out | by the build [on Windows](https://github.com/DavySc/pulse/actions/runs/52965190285), where all tests pass. I did not run it myself |

They go through *every* order of events with a host, two guests and two or three songs. What they look for: nobody has a
borrowed song outside the jam; no key press does what its sender did not mean; no song starts too early, or without
the host having it; the music never waits for ever; in the end all see the same.

Rules 7, 9 (for songs that left the queue) and 11 came out of this work; the draft before it lacked them. Rules 10 and
13 were choices that had to be made for it.

[`shared-listening-model.py`](shared-listening-model.py) stays for one thing that is not in the other two: a guest that
repeats a request after coming back, while the first one still arrives late.

**What this says nothing about:** larger jams; time, clocks and sound; songs that have partly arrived; `seek`, `back`,
`play`, `move` and `remove`; the invite code; members who send what they should not.

**Clocks that end waiting too early.** In both, waiting ends only when nothing else can help. A real clock does not know
that. So I changed one condition in a copy of `Jam.tla`, to let waiting end at *any* moment. The rules about what must
never happen still held in eight of the nine situations. The ninth, where both guests press a key, was too large to
finish in 25 minutes; with only one of them pressing, either one, they held. What must come *in the end* was not looked
at in this form. So the lengths of time in section 3.7 can be chosen by feel, as far as this shows: a clock that
is set badly costs a song or a moment of silence, and gives nobody a song they should not have.

### 3.9 Versions

`protocol` is two numbers, such as `1.0`. A different first number means no jam, with a message that says who must
update. A higher second number only adds fields and messages, which older versions pass over. This will happen often:
pulse updates itself when it starts, at most once a day, so two friends can easily be one version apart.

### 3.10 Through a relay

**The relay knows nothing of a jam.** It ties two connections together and copies bytes from one to the other. All of
this document stays as it is: the messages, the rules, the code, the proof and the host's yes. For a jam, a line
through the relay is just another line.

```
guest ── web connection ──> your server <── web connection ── host
  └────────────── encrypted from guest to host ──────────────┘
```

**On the server** a web server that is already there, such as nginx or Caddy, has the domain name and the certificate.
It passes one address, such as `https://example.org/pulse`, on to the relay, which only listens on the server itself.
The connection is a WebSocket: it starts as an ordinary web request on port 443 and then stays open, in both
directions.

**How a line is made**

1. The host opens a *control line* and gives the relay's password and the name of a room. Without the password nobody
   can open a room, so that strangers cannot use the server to pass on whatever they like. A company that inspects its
   traffic could read that password, so host from home and join from work.
2. A guest connects with the name of the room, twice: for messages and for songs.
3. For each, the relay gives the host a one-time number over the control line. The host makes a new connection with
   that number, and the relay ties the two together.
4. Guest and host agree on encryption *through* that line. Then comes `hello`, as at home.

| Between | Line of text | Answer |
|---|---|---|
| host to relay | `room 1 NAME PASSWORD` | `yes`, and later `knock NUMBER` for each line that a guest makes |
| guest to relay | `enter 1 NAME` | `yes` when the host has come |
| host to relay, on a new line | `take NUMBER PASSWORD` | `yes`; from then on the two are tied |
| relay to anyone | | `no REASON`: `no_room`, `full`, `password`, `version`, `busy`, `gone` |

**The code** then holds the name of the server and a secret of 128 bits, about 68 characters in all, for pasting. The
name of the room is computed from the secret, so that the relay never learns the secret itself.

**Encrypted from end to end.** Web encryption ends at the server, and in a company sometimes before it (section 8.6).
So there is a second layer inside, between guest and host. An earlier draft proposed TLS once more, with a certificate
for each jam. What is built is better suited: the [Noise protocol](https://noiseprotocol.org/noise.html), in the form
NNpsk0 with X25519, AES-256-GCM and SHA-256. Both sides make new keys for each connection, and only who knows the
secret of the code can take part. It needs no certificate, it is a published protocol and not one made up here, and it
can be compared to examples of others. The cryptography is that of Windows. It is used at home as well.

- What it gives: nobody without the code can read along or change anything. Whoever records everything and gets the
  code *later* still cannot read it, because the keys of each connection are gone.
- What it does not give: **everybody with the code has the same secret.** Someone who has the code *and* sits in
  between, such as the owner of the server, can pose as the host and read along. Among friends that is acceptable. It
  does mean that the code must not travel over a network one wants to keep out (section 8.6).
- **It has not been looked at by someone who does this for a living.** I read the code, and saw nothing that goes
  against the protocol. That is no such review.

**Things to get right**

- **Small buffers.** The relay holds at most 256 KB for each direction and stops reading when that is full. Otherwise
  a slow guest fills the server's memory, and a skip cannot stop a song (section 4.4).
- **Signs of life.** nginx [closes a WebSocket](https://nginx.org/en/docs/http/websocket.html) on which the other side
  is silent for 60 seconds. The song line is silent for minutes when everybody plays their own copy. So both sides
  send a WebSocket ping every 20 seconds, on every line.
- **Clocks.** The way over the server is longer, and may be uneven. The comparison of section 4.1 takes care of the
  first; the second costs half the difference.
- **Limits.** 8 rooms and 120 lines at a time, and 50 GB a day, so that a fault cannot use up what the server has for
  a month. There is no pause after a wrong password: it is long enough that guessing is hopeless, and a pause would
  let strangers lock out the host. They can still take up all lines for a while; then a jam cannot start, and nothing
  leaks.
- **If the server is gone,** it is as a lost connection. The people at home can go on with a jam on the home network.

**The relay is written in Blood** (`relay.blood`), for Linux. The web server does the web encryption, so Blood's own
is not used. How to set it up is in [`docs/relay.md`](https://github.com/DavySc/pulse/blob/e51fe69/docs/relay.md) on
that branch. It faces the internet, so section 8.5 goes for it too.

## 4. Clocks and drift

### 4.1 Comparing clocks

A guest works out the difference between its clock and the host's. It notes when its `ping` leaves (t1) and when the
`pong` arrives (t4). The host adds when it received (t2) and answered (t3). As in
[NTP](https://www.rfc-editor.org/rfc/rfc5905):

    difference = ((t2 - t1) + (t3 - t4)) / 2
    round trip = (t4 - t1) - (t3 - t2)

The difference is off by at most half the round trip, so short round trips are the good measurements. A guest sends 20
pings on joining, then one every second, and goes by the shortest round trip of the last 16. Sending songs
makes round trips longer, because routers let packets queue. That is one more reason to go by the shortest, and never
to fill the line completely (section 5.3).

**What cannot be seen.** If the way there is slower than the way back, half the difference stays as an error, and
nothing in the measurements gives it away. **Measured:** with 10 ms there and 50 ms back the two were 20 to 22 ms
apart, as the formula says. That is well within the aim of 100 ms.

Both sides use a clock that only runs forward, not the time of day, which can jump. `std.perf.now_ns` is one: on Windows
it is `QueryPerformanceCounter`, according to the trial session, which read Blood's source. After a laptop has slept,
compare anew.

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
truth. The end of a block is always noticed too late and never too early. So of the last 50 blocks, about a second, the
one noticed soonest tells best when the card began. From that follows when each *coming* block will be heard. Later,
`waveOutGetPosition` can give the position
[in samples](https://learn.microsoft.com/en-us/windows/win32/api/mmeapi/nf-mmeapi-waveoutgetposition); Microsoft states
no accuracy for it.

**Correcting.** When a block is *written*, compare the sample it begins with to the one that is due when it will be
heard. That way the 0.4 s of sound that is already waiting does not matter, and no error is corrected twice. Smooth the
result over about 20 blocks.

| Smoothed error | What to do |
|---|---|
| under 0.5 ms | nothing |
| up to 100 ms | leave out or double one sample in each block of 20 ms, so 1 in 882 at 44,100 Hz |
| more | jump, with a very short fade |

**Measured:** this held two cards that were 500 millionths apart, where two common ones differ by 200 at most, within
4 ms on an even line. Without
it they were 21.5 ms apart after 45 seconds. An earlier draft allowed 1 in 2,000 samples. That is 500 millionths, and
could only just keep up with such a pair, never catch up.

One sample in 882 changes the pitch by a fiftieth of a semitone, and makes 50 ms good in 45 seconds.
[Snapcast](https://github.com/badaix/snapcast) corrects with single samples too. Whether one can hear it was not
tried. The limit of 0.5 ms may be too tight for a real card, whose blocks may end less evenly. It belongs in
`Player.fill`, and the position has to count it. This breaks the README's promise that songs play exactly as they are in
the file, but only in a jam, and the README must say so.

### 4.4 Without a stutter

**One loop, no threads, at first.** The earlier draft gave networking a thread of its own. The trial did without:
sockets that never wait, looked at in the same loop that fills the ring. **Measured:** no gap in the sound, also while
a song came in at 5 Mbit/s. That is simpler, so start there, with these conditions:

- **In a jam the loop wakes about every 4 ms,** not every 33 ms as now, because it notes when messages arrive. The
  picture is still drawn 30 times a second at most. **Measured:** at 33 ms the two were up to 17 ms apart instead of
  up to 3. Even that is within the aim, so a busy moment does no harm. Outside a jam nothing changes.
- **The console must allow it.** pulse waits for a key with a deadline (`main.blood`). Whether that wakes up after 4
  ms on Windows was not tried: the trial had no keyboard and no picture. `WSAPoll` [watches sockets
  only](https://learn.microsoft.com/en-us/windows/win32/api/winsock2/nf-winsock2-wsapoll), so one wait for both is not
  possible.
- **Nothing in the loop may take long.** The trial read the whole file before it began. pulse has to read a song in
  small pieces while sending it, and a slow disk or a network drive could hold up the loop.

If one of the last two fails, networking and reading move to a thread after all, which then notes the time of arrival.

**Never hand over more than a small piece.** **Measured:** on Windows a single `send` that does not wait took a whole
song of 7 MB at once. From then on a skip cannot stop it, a pause on the same line waits behind it, and "sent" says
nothing about what has arrived. So the limit has to be in pulse: the listener asks for each piece, and only then is it
handed over (section 5.3).

### 4.5 What the trial did and did not show

The [trial](https://github.com/DavySc/pulse/tree/fb5f21c) is a separate small program on the branch
`claude/eager-pascal-qe1nsg`, not part of the player. Another session wrote it and
[ran it](https://github.com/DavySc/pulse/actions/runs/52947879535) on 31 December 2026. I read its code and took the
numbers from its log.

Two processes on one Windows machine of GitHub talked over two TCP connections. A small program between them added
delay and limited the speed. A made-up song of 60 seconds, 0.96 Mbit/s, went from one to the other while both played
for 45 seconds. The sound cards were *imitated*: whole blocks of 20 ms, a ring of 20, and 500 millionths apart. The
clocks differed by 60 millionths and 5,000 seconds.

| The line | Apart: 95% of the time within | Most |
|---|---|---|
| nothing between | 3.1 ms | 3.4 ms |
| like a home network: 2 ms each way, up to 4 ms more at random, 50 Mbit/s | 1.9 ms | 2.3 ms |
| like two homes: 25 ms each way, up to 15 ms more, 5 Mbit/s | 2.2 ms | 2.6 ms |
| the same, 10 ms there and 50 ms back | 21.3 ms | 21.9 ms |
| like two homes, with a loop that sleeps 33 ms | 15.5 ms | 16.7 ms |
| like a home network, without correcting | 20.5 ms, and growing | 21.5 ms |

In all six the song arrived undamaged, and the sound had no gaps. It was one run of each.

**Shown:** Blood's networking works on Windows for this; the way of comparing clocks, starting together and correcting
works, against cards and clocks that are wrong by a known amount.

**Not shown:** real sound cards and the timing of `winmm`; two real computers; Wi-Fi, Tailscale and Windows Firewall;
whether correcting can be heard; skipping, pausing and joining late; more than one guest; the code, the proof and
hostile input. It only talks to its own computer. The loudest unknown is the first: all numbers above are about
*arithmetic* that is right, not yet about what comes out of a loudspeaker.

## 5. The shared library and the songs

### 5.1 One list out of many

Each guest sends its list to the host in the background, album by album: title, artist, year, format, and for each
song its random name (section 3.4), title, track number, length, size, ReplayGain values and fingerprint. The host
passes the list on. When a song has several owners it keeps the names that each of them gave it, and shows one.

- **Size.** 10,000 songs take about 1 MB (counted on a made-up list with ordinary lengths). With four people of
  10,000 songs each, the host sends about 13 MB, less than one song. So the whole list is sent, and searching it stays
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
with `--share`, or else all that this pulse was started with; later, a key on an album keeps it out for good. File
names, folders, comments and other tags are never sent.

### 5.2 What is sent of a song

Not the file itself. Tags can hold things nobody meant to share, such as a buyer's name. The owner sends a small new
FLAC file: the mark `fLaC`, STREAMINFO, and the frames as they are, up to the last sample. Comments, pictures, padding,
and anything that some program put behind the sound stay behind. Everything else pulse shows is in the list already.
The cover is sent as the 64 by 64 pixels that `cover.blood` keeps, so that nobody has to decode a picture from
someone else. The waveform is computed at the listener.

pulse reads songs from files now, and this needs work in three places:

- `Stream` opens a path and reads with `Fs.read_at`. It must also be able to read from memory. In the trial it did so
  unchanged, because the guest ran with Blood's `MemFs`, files that exist only in memory. That also makes it
  impossible to write a borrowed song to disk by accident. But pulse needs its own real files at the same time, so how
  to have both next to each other is to be worked out.
- `Stream` takes missing bytes for the end of the song. (In the trial it never ran dry, so this did not show.) It must
  learn "not here *yet*", or a slow line would make the player go on to the next song.
- `Library.path` is used for playing, the waveform and the session. A borrowed song has no path.

### 5.3 Sending ahead

The listener asks for pieces with `want`, so it is never sent more than it can take. The order is: the song that
plays, then the next. No others are sent. At most two pieces of 64 KB are on their way to each guest. That keeps the
line free enough for messages, and it is the only thing that lets a skip stop a song (section 4.4). The host asks the
owner in the same way, and passes pieces on as they come in.

- **As planned.** At 10 Mbit/s, the next song is there well before it is needed. Songs follow each other without a gap,
  as they do now.
- **A skip to a song that has not been sent.** All that was on its way stops. The host asks the owner, everybody fills
  up with the first 5 seconds, says `ready`, and it starts half a second later. That is some 2 to 4 seconds with
  10 Mbit/s everywhere (**assumption**, computed and not measured). Meanwhile the screen says "getting it from Chris…".
- **Someone is slow.** `ready` means: 5 seconds are here, *and* they come in faster than they are played. The host
  waits a limited time (section 3.7), and shows for whom.
- **A song runs dry in the middle.** That listener hears silence, and joins in again at the right place once there are
  5 seconds. The others go on. If it happens to the host's own supply, everybody waits.
- **A jump forward** past what has arrived waits in the same way. Finding a place in a part that is not there is left
  for later.

If the measured speed cannot carry the music, pulse says so on joining, before anybody is disappointed.

### 5.4 Memory

The song that plays and the next, about 60 MB, with a limit of 256 MB. What has been played goes first. A mix of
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
| started, and the host has all of it | played to its end, then gone |
| still waited for, or not wholly here | everybody goes on to the next song |
| in the queue | goes from the queue, also when already sent |
| also owned by someone who is there | stays |

Strictly, the song that is on should stop too. Cutting off the music for everybody because one person goes to bed
seems worse than the few minutes it lasts. This is a proposal and not yet decided, see the end of section 9.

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
  "exclusive right to authorise or prohibit direct or indirect, temporary or permanent reproduction by any means and
  in any form" (article 2). So a copy in memory is a copy too.
- The same directive gives them the right over "any communication to the public of their works, by wire or wireless
  means" (article 3(1)), and gives record companies a right over making recordings available (article 3(2)).
- It exempts some copies that are "transient or incidental" and part of a technical process (article 5(1)), and lets
  countries allow copies "made by a natural person for private use", if the makers get "fair compensation" (article
  5(2)(b)). Countries differ in what they did with that.
- About "the public": in the case Mircom, on sharing pieces of files with BitTorrent, the EU's Court is reported to
  have found making available to the public, "aimed at an indeterminate number of potential recipients" and involving
  "a fairly large number of people" ([summary by a law
  firm](https://www.wiggin.co.uk/insight/court-of-justice-of-european-union-rules-on-copyright-infringement-in-peer-to-peer-networks-case);
  I did not read the judgment).
- United States, [17 U.S.C. § 101](https://www.law.cornell.edu/uscode/text/17/101): to perform "publicly" includes a
  place where there is "a substantial number of persons outside of a normal circle of a family and its social
  acquaintances", and also to transmit a performance "to the public". [§
  106](https://www.law.cornell.edu/uscode/text/17/106) gives a separate right over performing sound recordings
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
public rooms and no finding strangers; nothing stored; access that ends on leaving. None of this makes something allowed
that is not.

**A relay changes something here.** At home and over a private network no server is involved. With a relay, whoever
owns the server passes the music on, even if they cannot read it. I do not know what that means for them, and it is
one more question for the same lawyer. The terms of the company that rents out the server may say something about it
too. pulse should not come with a relay that is ready for everybody: each group uses its own.

## 8. Security and privacy

### 8.1 What others get to see

| Who | Sees |
|---|---|
| Whoever has the invite code | the host's addresses; and can knock, as long as the jam lasts |
| Members | all names, everybody's shared list, whose each song is, and who picked it; borrowed songs, while there |
| The host | also the address and pulse version of each guest |
| Someone on the network between | that there is a connection and how much goes over it; not the music or the lists, if the encryption of section 3.10 is sound |

Never sent: file names, folders, other tags, the full-size cover, what someone kept out, or what they play outside a
jam. Section 8.3 is about what can be *reached*. The name is what the person types; pulse does not take it from Windows.

### 8.2 Encryption and who gets in

Blood's own site says: "cryptography and TLS are unaudited. do not use them in production"
([blood-lang.org](https://blood-lang.org/)). With only skips and pauses on the line that mattered little. Now there
are libraries and music on it.

- **pulse only takes part on networks that are private.** The host accepts connections only from addresses of home
  networks (10.x, 172.16 to 172.31, 192.168.x) and of Tailscale ([100.64 to
  100.127](https://tailscale.com/docs/concepts/tailscale-ip-addresses), and
  [fd7a:115c:a1e0::/48](https://tailscale.com/docs/reference/reserved-ip-addresses)). Someone who opens a port in
  their router still gets no jam with the open internet. This is a limit in the program, not a line in a manual.
- **Between homes the private network encrypts**, [from end to
  end](https://tailscale.com/docs/concepts/tailscale-encryption), also over Tailscale's relays. At home the Noise
  protocol does (section 3.10). As long as nobody has reviewed how that is done, do not lean on it on the Wi-Fi of a
  hotel or a school.
- **Who gets in** takes three things: reach, the secret, and the host's yes. Both sides send an HMAC-SHA-256 of the
  secret and both nonces, with a different word in it for host and guest. The song connection needs the ticket from
  `welcome`. This keeps out people without the code. It does not stop someone who can change the traffic, who could
  take over a connection after the proof; against that only encryption helps.
- **Encryption by pulse itself** uses what Windows has, not Blood's. **Measured:** Windows' own TLS works from Blood
  on a Windows machine of GitHub ([trial](https://github.com/DavySc/pulse/actions/runs/53050314467), made and run by
  another session; I read the log). Three websites and a download of 20 MB came through. Expired, self-signed and
  otherwise wrong certificates were all refused. A step took at most 0.17 ms once connected, and 12 ms while
  connecting. That is fast enough for the loop of section 4.4. pulse only ever *calls* a server, so it needs no
  certificate of its own. From guest to host there is the Noise protocol inside (section 3.10), also at home. That has
  not been reviewed by a specialist.

### 8.3 Only music that pulse can see

> Only music files visible to pulse should be reachable.

This is a requirement, and everything else gives way to it. "Visible to pulse" means the FLAC files in its library:
those it found in the folders or files it was started with, or fewer with `--share`. The design keeps to it like this:

1. **No path ever comes from outside.** One asks for a song by the random name it has in this jam. The owner's pulse
   looks that up in a table in its own memory, made when the jam began. The table leads to a track, and only the
   library leads from there to a file. What is not in the table does not exist.
2. **No path ever goes outside.** Lists hold tags and lengths. There is no message for folders or file names. If a file
   has no title tag, pulse now shows the *file name* as the title, and the *folder name* as the album (`Library.push`).
   In a jam it says "Untitled" and "Unknown album" instead. `Track` has to remember which it was.
3. **Only sound.** What is sent is made up of STREAMINFO and frames (section 5.2). When it opens the file, the owner's
   pulse checks that it still is the song from the list, with the same STREAMINFO. If not, the answer is `gone`. So a
   file that was put in its place later is not sent.
4. **Only what is on or about to be.** A song is sent when it is the current one or the next in the queue.
   Nobody can fetch a library unseen: what is asked for is on everybody's screen.
5. **Only members, only now, only reading.** Nothing is sent before the host's yes. The table is thrown away when the
   jam ends. No message can write, change, delete or start anything; asking to play something changes the queue only.

**What this does not cover.** pulse itself can read whatever its user can. If a fault in it let someone take it over,
these rules would not hold. That is why the code that handles input is to be small, and is tested the hardest.

**Tests, which must pass before a first release:**

| Ask for or send | Must happen |
|---|---|
| a song name that was never given out; one from an earlier jam; one of a song kept out by `--share` | the same answer for all, `gone`, and no file is opened |
| a path, `..`, a drive letter, a network path or a null byte where a song name belongs | the connection closes, and no file is opened |
| a song that is in the list and not in the queue | `gone` |
| a part before the start, past the end, or with a length that overflows | the connection closes |
| anything but `hello` before the proof; a song before the host's yes, with a wrong ticket, or after `bye` | the connection closes |
| cut-off messages, too long ones, text that is not UTF-8, unknown messages, random bytes | never a crash or a hang; only an unknown *message* is passed over |
| a file replaced, removed or cut short after the list was made | `gone`, and the jam goes on |
| a file with a private comment, a picture, and text behind the sound | none of that is in what was sent |
| a file without tags | neither its name nor its folder is in any message |
| all that is sent in a whole jam, searched for the path of the library and the Windows user name | not found |

"No file is opened" can be tested directly: in Blood all access to files goes through `std.sys.Fs`, which functions have
to declare (`needs`). The code that reads messages must do without it. Whether a test can put a counting stand-in there
is to be checked.

### 8.4 The private network: limit it to pulse

**Read this before sharing a computer.** With Tailscale's [standard
rules](https://tailscale.com/docs/reference/examples/acls) (`"src": ["*"]`, `"dst": ["*:*"]`), a friend to whom you
share your computer can try *every* port on it, not only pulse's. The documentation counts friends you share with
[among that `*`](https://tailscale.com/docs/reference/syntax/policy-file). pulse cannot prevent this.

**The host does this once.** Guests need none of it: they share nothing, so nothing of theirs can be reached.

1. Open [Access controls](https://console.tailscale.com/admin/acls) in Tailscale, and there the text of the policy.
2. Take out the rule that allows everything (the part `"acls": [...]`, or a `grants` rule with only stars). Rules only
   add: as long as that one is there, the new ones limit nothing.
3. Put this in its place, and save:

   ```json
   "grants": [
     { "src": ["autogroup:member"], "dst": ["*"], "ip": ["*"] },
     { "src": ["autogroup:shared"], "dst": ["*"], "ip": ["tcp:7857"] }
   ],
   ```

   The first line keeps your own devices working as before. The second is for everybody you share something with: only
   pulse's port, and only on the computer you shared.
4. Only then share the computer: Machines, the computer, Share, and send the link.
5. Let a friend check. In PowerShell, with your computer's Tailscale address:

   ```
   Test-NetConnection 100.x.y.z -Port 7857    # True, while a jam is on
   Test-NetConnection 100.x.y.z -Port 445     # must be False: Windows file sharing
   Test-NetConnection 100.x.y.z -Port 3389    # must be False: Remote Desktop
   ```

These lines follow the documented form, but **I have not tried them**; that is part of step 0. If you share other things
with other people through Tailscale, the second line limits those too, and they need a line of their own.

**If you skip it,** whatever listens on your computer and is let through by Windows Firewall can be reached by those
friends: Windows file sharing and Remote Desktop if they are on, a media server, a program under development. Most ask
for a password, and some do not. No other computer of yours is reachable, and strangers still cannot get in. I found
nothing in Tailscale's documentation about whether Windows Firewall stops its traffic, so do not count on it.

**With everybody in one network** it is wider still: by default each member can reach every port of every computer in
it, in both directions. Then the first line has to become `"dst": ["autogroup:self"]`, so that everybody reaches only
their own devices, and the second `"src": ["autogroup:member"]`.

**To stop a friend's access,** take back the share in Tailscale. Leaving a jam does not do that. To close everything for
a while, untick
["Allow incoming connections"](https://tailscale.com/kb/1072/client-preferences) in Tailscale's menu; then no jam can be
hosted either.

**How pulse helps.** `pulse --jam` shows this advice the first time, with the lines ready to copy. Later, a host could
ask a guest's pulse to try ports 445 and 3389 and report. Only when the host asks: trying someone's ports unasked is
not polite.

At home none of this changes anything: who is on your Wi-Fi can already try those ports.

### 8.5 Input from others

Friends too can have a version with a fault, or a broken file.

- **The FLAC decoder now gets data from others.** That is the largest new risk. Before the first release it must be
  fed many damaged and made-up files, to see that it never crashes, hangs or takes all memory. Whether it can do harm
  beyond that depends on Blood, and I did not look into it.
- STREAMINFO and the size must be those of the list. Limits: 1 GB for a song, 8 channels, 24 hours, 655,350 Hz.
- Check each length before making room for it, and that text is UTF-8. A connection that breaks a rule is closed.
- Before the host's yes: small messages only, and at most 4 waiting connections.
- Limits: 6 members, 100,000 songs each, 200 entries, 200 bytes for each text, 10 requests a second.
- All text goes through `clean`, since control characters could take over the terminal.

### 8.6 The relay and the work laptop

**What each can see**

| Who | With web encryption only | With encryption from end to end too |
|---|---|---|
| Whoever is on the network between | that you talk to this server, when, and how much | the same |
| The server, and who rents it out | **everything: titles and music** | who connects from which address, when, and how much |
| A company that inspects its traffic | **everything** | that it is not a website, when, and how much |

Inspecting works like this: the company puts a certificate of its own on its laptops, and opens and closes the
encryption in between. Windows trusts that certificate, so pulse would not notice. That is why the second layer is in
the first version of the relay.

**So do not send the code through your work.** Not by work mail, not in a work chat. A company that has the code and
opens the web encryption could read along after all. Send it to your phone and type or scan it over, or read it out.
And programs of the company on the laptop itself can always see more than what goes over the network.

**On a work laptop**

- **Ask first whether it is allowed.** It is the employer's computer. There can be rules about own programs, about
  music, and about what goes over the network. pulse is not signed, and a company can block programs it does not know.
- **pulse does not get around a block.** It makes an ordinary connection to a named server. If that is stopped, pulse
  says so and stops. It does not pretend to be something else and does not try other ways.
- **Many companies let web traffic out only through a proxy.** The trial above connects directly, and would fail
  there. Windows' WinHTTP [can find
  out](https://learn.microsoft.com/en-us/windows/win32/winhttp/winhttp-autoproxy-support) which proxy to use, and it
  speaks WebSocket. Whether it also signs in to a proxy for a WebSocket I did not find. So first see whether there is
  one.
- **Nothing needs to be on it.** One can join without any music of one's own. What is borrowed stays in memory only
  (section 6.1).

**Three small tries on the laptop, before anything is built.** None of them needs more than what is there:

1. Does `pulse.exe --version` run?
2. Does a browser open a page on your domain?
3. In Settings, Network, Proxy: is one filled in? If you see none, the company can still use one that is found
   automatically.

If the first or second fails, a relay does not help, and that is good to know beforehand.

## 9. In steps

### 9.1 What is built, and how it differs

Another session built a first jam on the branch `claude/eager-pascal-qe1nsg`, for the home network and through a relay
(at commit `e51fe69`). It is not merged and not released. This list comes from that session. I read the parts for the
relay and the encryption, and saw that the build on Windows passes. I did not try it.

| Here | Built |
|---|---|
| `state` has a `revision`, `next` and `next_at` | none of these: one TCP line keeps the order, and each start is announced 600 ms ahead. So songs do not follow each other without a gap yet |
| `want` has `song`, `from`, `until`; pieces of 64 KB | `song` and `upto`; pieces of at most 32 KB, with 128 KB on their way; each also carries the size of the song |
| the host "has the song" | two stages: enough to *begin*, and *all* of it. Only then may a song go on when its owner leaves. This is better, and holds here too |
| `--share` | not there: what pulse was started with is shared |
| `play` a song now | Enter adds it to the queue |
| coming back within 30 seconds | in the rules, not yet in the player |
| IPv6 | not there |
| a company proxy with an address of its own | not there |
| the relay restarts during a jam | the jam ends for the guests, and the host has to start anew |

**Measured** by that session, with two whole programs on Linux and *imitated* sound cards 200 to 300 millionths apart:
at most about 1.5 ms apart, and about 2 ms for a guest who came late over a line like that between two homes. On
Windows two programs went through a whole jam in real consoles, without a sound card.

**Measured** through the relay, also by that session and with imitated cards: three programs with 12 ms each way
stayed within about 5 ms. Of 22 MB that passed the relay, none held a title, a tag or a message. A line survived 70
seconds of silence behind nginx. On Windows a whole jam went over port 443 with Caddy, and a server with an untrusted
certificate was refused before the password was sent. Not tried: a real server on the internet, and a work laptop.

### 9.2 The steps

**Step 0: find out.** Four things can stop this, so they come before any building:

1. The question of section 7, put to someone who knows.
2. ~~Does Blood's networking work on Windows without a stutter in the music?~~ Yes, in a first trial (section 4.5) and
   in the version of section 9.1, though without a real sound card.
3. Two real computers with real sound cards and one song: how far apart are they after a start at an agreed time, and
   after 30 minutes? Record both with one microphone. Listen for the corrections too. The arithmetic for this is now
   shown to work with imitated cards.
4. Two Tailscale accounts: does the setup of section 8.4 let pulse's port through and nothing else? Can a host's
   computer without administrator rights let guests in through Windows Firewall?

**Step 1: the smallest useful version** (built, not released; section 9.1). Two or three people on a home or private
network. Invite code and the host's yes. The whole shared list with owners, or one folder with `--share`. Pick, add,
skip, pause. The FLAC through the host, the current and the next song ahead, waiting until all are ready. Correcting
drift. Everything dropped on leaving, and no session saved. All of section 8.3 with its tests, and the advice of 8.4:
these are not for later. Without: jumping within a song, changing the queue's order, covers, coming back after a lost
connection (that is leaving, and then joining again).

One could start smaller, with only one's own files as in the first draft. It would test clocks and control without
section 7. But it is not what is wanted, so I see it as a test build on the way and not as a version for others.

**Step 2: comfort.** Coming back within 30 seconds, jumping, the order of the queue, covers, keeping albums out,
the delay setting for Bluetooth, finding jams on the home network, 6 people.

**Step 3: through a relay,** for jams between homes and on a work laptop (section 3.10; built, not released). Left:
the three tries on the laptop, setting it up on the real server, a jam over it, and a review of the encryption by
someone who does that for a living.

**Step 4: directly from owner to listener,** where the network allows it, and otherwise through the host as before. It
makes a slow host less of a problem. If that is not enough, a lossy form.

**Step 5: only if wanted.** The jam goes on when the host leaves; tighter timing for loudspeakers.

**Settled by the user:** one shared library in a jam, access that ends on leaving, everybody curates, only music that
pulse can see. Between homes a relay on their own server; a private network is fine too.

**Still open:** whether the song that is on may finish when its owner
leaves (6.2; proposed: yes), and whether everything is shared unless kept out, or nothing unless chosen (5.1;
proposed: everything, with the number shown first).

## 10. To find out first

I did not compile anything for this document. What is said about Blood comes from its published documentation for
0.0.26, in which Windows is called experimental, and from the trial of section 4.5.

**Answered since:** listening and connecting work on Windows without waiting; small messages are sent at once,
since Blood sets `TCP_NODELAY` by itself (read in its source by the trial session); `std.perf.now_ns` only runs forward.

**Still open:**

1. Does waiting for a key with a deadline of 4 ms really take 4 ms in a Windows console?
2. Does reading a song from disk in small pieces ever hold up the loop?
3. Can real files and `MemFs` be used next to each other in one program?
4. How often does Windows really report a finished block, and how evenly?
5. What does Windows Firewall ask of a host without administrator rights?
   [Older Microsoft documentation](https://technet.microsoft.com/library/cc766312.aspx) says that an exception takes an
   administrator, and pulse installs without one.
6. What upload speed do the friends have for whom this is meant?
7. How many songs of two real libraries have the same MD5?
8. Is leaving out or doubling a sample ever audible, on a held piano note for instance?
9. How large are real FLAC files, and lists of real libraries?
10. Does Windows Firewall look at traffic that comes in through Tailscale?
11. Does the work laptop let pulse run, and let it reach the server? Is there a proxy (section 8.6)?
12. Who can review the encryption of section 3.10?
13. How much traffic a month is included with the server?
