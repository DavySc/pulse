-------------------------------- MODULE Jam --------------------------------
(* Listening together: who decides what, and who may hold which song.       *)
(* The rules are those of docs/shared-listening.md, sections 3.6, 3.7 and 6. *)
(* What must hold is stated at the end, apart from how it is brought about.  *)
(*                                                                           *)
(* Not in here: time, clocks and sound (jam_trial.blood is about those),     *)
(* parts of songs, seeking, the proof of the invite code, hostile members.   *)
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS
    Guests,         \* everybody but the host
    Songs,
    Owners,         \* for each song, who has the file: a set of members
    FirstQueue,     \* the songs that are in the queue at the start
    Late,           \* the guests who are not there yet at the start
    Press1,         \* the guests who may press a key, once
    Break1,         \* the guests whose connection may break, once
    MayLeave, MayStick, MayEnd,     \* who may leave or get stuck; may the host end it
    Off             \* the rule that is left out, to see what it is for; "" for none

Host == "host"
Members == Guests \cup {Host}
Rule(name) == Off # name

VARIABLES
    h,          \* what the host knows and decides
    held,       \* the songs each member has enough of to begin, their own and borrowed
    whole,      \* the songs the host has all of
    at,         \* where each guest is by its own account: out, joining, in, lost
    view,       \* what each guest was last told
    told,       \* the entry each guest last said to be ready for
    down, up,   \* messages under way, from and to the host, in order
    coming,     \* songs under way to each guest: another connection, so in no order with `down`
    going,      \* songs under way from each guest to the host
    cut,        \* guests whose connection is broken, which the host has yet to deal with
    stuck,      \* guests that no song reaches, and that send none
    over,       \* the host has ended the jam
    left,       \* what each guest may still do: asks, breaks
    bad         \* what went wrong, if it is something that happens and is gone

vars == <<h, held, whole, at, view, told, down, up, coming, going, cut, stuck, over, left, bad>>

Own(m) == {s \in Songs : m \in Owners[s]}
SongsIn(q) == {q[i].song : i \in 1..Len(q)}
\* Only the song that is on and the next are sent.
Window(q) == {q[i].song : i \in 1..(IF Len(q) < 2 THEN Len(q) ELSE 2)}
\* What the host tells: always all of it.
Told(x) == [queue |-> x.queue, started |-> x.started, playing |-> x.playing]
Nothing == [queue |-> <<>>, started |-> FALSE, playing |-> FALSE]
Present(x) == x.here \cup x.lost \cup {Host}
OwnerIn(s, who) == Owners[s] \cap who # {}

Init ==
    /\ h = [queue |-> [i \in 1..Len(FirstQueue) |-> [id |-> i, song |-> FirstQueue[i]]], next |-> Len(FirstQueue) + 1,
            started |-> FALSE, playing |-> TRUE, ready |-> {}, here |-> Guests \ Late, lost |-> {}]
    /\ held = [m \in Members |-> Own(m)]
    /\ whole = Own(Host)
    /\ at = [g \in Guests |-> IF g \in Late THEN "out" ELSE "in"]
    /\ view = [g \in Guests |-> IF g \in Late THEN Nothing ELSE Told(h)]
    /\ told = [g \in Guests |-> 0]
    /\ down = [g \in Guests |-> <<>>] /\ up = [g \in Guests |-> <<>>]
    /\ coming = [g \in Guests |-> {}] /\ going = [g \in Guests |-> {}]
    /\ cut = {} /\ stuck = {} /\ over = FALSE
    /\ left = [g \in Guests |-> [asks |-> IF g \in Press1 THEN 1 ELSE 0, breaks |-> IF g \in Break1 THEN 1 ELSE 0, joins |-> 1]]
    /\ bad = ""

-----------------------------------------------------------------------------
(* The host. Every change goes through Decide, which starts the song if that *)
(* can be done now, and tells everybody.                                     *)

\* The song that is on is over; the next one waits its turn.
Pass(x) == [x EXCEPT !.queue = Tail(x.queue), !.started = FALSE, !.ready = {}]

\* Everybody who is here has it. Those who are lost are not waited for.
CanStart(x, hh) == x.queue # <<>> /\ ~x.started /\ Head(x.queue).song \in hh /\ x.here \subseteq x.ready
Look(x, hh) == IF CanStart(x, hh) THEN [x EXCEPT !.started = TRUE] ELSE x

\* A song goes with its last owner. The one that is on may finish, if the host has all of it.
Purge(x) ==
    IF ~Rule("a song goes with its owner") \/ x.queue = <<>> THEN x
    ELSE LET Stays(e) == OwnerIn(e.song, Present(x))
             first == Head(x.queue)
             rest == SelectSeq(Tail(x.queue), Stays)
         IN IF Stays(first) \/ (x.started /\ first.song \in whole)
            THEN [x EXCEPT !.queue = <<first>> \o rest]
            ELSE Pass([x EXCEPT !.queue = <<first>> \o rest])

\* `hh` is what the host holds now, `off` whom nothing can reach, `sent` who is told in any case. `asis`: do not
\* look whether the song can start. `wrong` is what else went wrong, or "".
DecideWith(x, hh, got, off, sent, asis, wrong) ==
    LET y == IF asis THEN x ELSE Look(x, hh)
        begins == y.started /\ (~h.started \/ Head(y.queue).id # Head(h.queue).id)
        song == Head(y.queue).song
        early == ~asis /\ \E g \in y.here : at[g] = "in" /\ song \notin held[g]
    IN  /\ h' = y
        /\ down' = [g \in Guests |->
              IF g \in y.here /\ g \notin off /\ at[g] # "out" /\ (Told(y) # Told(h) \/ g \in sent)
              THEN Append(down[g], [t |-> "state", v |-> Told(y)]) ELSE down[g]]
        /\ held' = [held EXCEPT ![Host] = Own(Host) \cup (hh \cap SongsIn(y.queue))]
        /\ whole' = Own(Host) \cup (hh \cap got \cap SongsIn(y.queue))
        /\ bad' = IF bad # "" THEN bad
                  ELSE IF wrong # "" THEN wrong
                  ELSE IF begins /\ song \notin hh THEN "a song starts that the host does not have"
                  ELSE IF begins /\ early THEN "a song starts before everybody has it"
                  ELSE ""
Decide(x, off, sent, asis, wrong) == DecideWith(x, held[Host], whole, off, sent, asis, wrong)

\* What the host has the start of and will not get the rest of: nobody is sending it any more.
Half(g) == {s \in held[Host] \ whole : \A k \in Guests \ {g} : s \notin going[k]}
\* Someone goes, or is lost. A song that was cut off is not there, and cannot be played to its end.
Without(x, g, asis) ==
    LET hh == held[Host] \ Half(g)
        y == IF x.queue # <<>> /\ x.started /\ Head(x.queue).song \in Half(g) THEN Pass(x) ELSE x
    IN DecideWith(Purge(y), hh, whole, cut, {}, asis, "")

Handle(g) ==
    /\ ~over /\ up[g] # <<>>
    /\ LET m == Head(up[g]) IN
        /\ up' = [up EXCEPT ![g] = Tail(@)]
        /\ CASE m.t = "hello" ->
                  /\ Decide([h EXCEPT !.here = @ \cup {g}], cut, {g}, FALSE, "")
                  /\ cut' = cut
             [] m.t = "back" ->
                  /\ cut' = cut \ {g}
                  /\ IF g \in h.here \cup h.lost
                     THEN Decide([h EXCEPT !.here = @ \cup {g}, !.lost = @ \ {g}], cut \ {g},
                                 IF Rule("whoever is back is told all") THEN {g} ELSE {}, FALSE, "")
                     ELSE /\ down' = [down EXCEPT ![g] = Append(@, [t |-> "refused"])]
                          /\ UNCHANGED <<h, held, whole, bad>>
             [] m.t = "bye" ->
                  /\ Without([h EXCEPT !.here = @ \ {g}, !.lost = @ \ {g}, !.ready = @ \ {g}], g, ~Rule("looks again when someone goes"))
                  /\ cut' = cut
             \* Whoever has been given up on has nothing to say any more.
             [] m.t \in {"ready", "skip", "playing", "add"} /\ g \notin h.here -> UNCHANGED <<h, down, held, whole, bad, cut>>
             [] m.t = "ready" /\ g \in h.here ->
                  /\ Decide(IF h.queue # <<>> /\ (m.id = Head(h.queue).id \/ ~Rule("ready names the entry"))
                            THEN [h EXCEPT !.ready = @ \cup {g}] ELSE h, cut, {}, FALSE, "")
                  /\ cut' = cut
             [] m.t = "skip" /\ g \in h.here ->
                  /\ LET hit == h.queue # <<>> /\ (m.id = Head(h.queue).id \/ ~Rule("skip names the entry"))
                     IN Decide(IF hit THEN Pass(h) ELSE h, cut, {}, FALSE,
                               IF hit /\ m.id # Head(h.queue).id THEN "a skip hits a song its sender did not see" ELSE "")
                  /\ cut' = cut
             [] m.t = "playing" /\ g \in h.here ->
                  /\ LET p == IF Rule("a request says what should be") THEN m.want ELSE ~h.playing
                     IN Decide([h EXCEPT !.playing = p], cut, {}, FALSE,
                               IF p # m.want THEN "a request to pause starts the music, or the other way round" ELSE "")
                  /\ cut' = cut
             [] m.t = "add" /\ g \in h.here ->
                  /\ Decide(IF OwnerIn(m.song, Present(h))
                            THEN [h EXCEPT !.queue = Append(@, [id |-> h.next, song |-> m.song]), !.next = @ + 1]
                            ELSE h, cut, {}, FALSE, "")
                  /\ cut' = cut
    /\ UNCHANGED <<at, view, told, coming, going, stuck, over, left>>

HostRest == UNCHANGED <<at, view, told, up, coming, stuck, over, left>>

SongEnds ==
    /\ ~over /\ h.queue # <<>> /\ h.started /\ h.playing
    /\ Decide(Pass(h), cut, {}, FALSE, "") /\ HostRest /\ UNCHANGED <<going, cut>>

\* Only allowed when it is needed, so that nothing else can hide behind it.
WaitedEnough ==
    /\ ~over /\ Rule("waiting has an end") /\ h.queue # <<>> /\ ~h.started
    /\ LET s == Head(h.queue).song IN
        /\ \/ (h.here \cap stuck) \ h.ready # {}
           \/ s \notin held[Host] /\ Owners[s] \cap (h.here \ stuck) = {}
        /\ IF s \in held[Host] \/ ~Rule("what the host lacks is passed over")
           THEN Decide([h EXCEPT !.started = TRUE], cut, {}, TRUE, "")
           ELSE Decide(Pass(h), cut, {}, FALSE, "")
    /\ HostRest /\ UNCHANGED <<going, cut>>

HostNotices(g) ==
    /\ ~over /\ g \in cut /\ g \in h.here
    /\ LET x == [h EXCEPT !.here = @ \ {g}, !.lost = @ \cup {g}] IN
        Without(x, g, ~Rule("looks again when someone goes"))
    /\ HostRest /\ UNCHANGED <<going, cut>>

HostGivesUp(g) ==
    /\ ~over /\ g \in h.lost
    /\ Decide(Purge([h EXCEPT !.lost = @ \ {g}, !.ready = @ \ {g}]), cut, {}, FALSE, "")
    /\ HostRest /\ UNCHANGED <<going, cut>>

\* First the start of a song comes in, and then the rest.
HostGets(g, s) ==
    /\ ~over /\ s \in going[g]
    /\ IF s \notin SongsIn(h.queue)
       THEN going' = [going EXCEPT ![g] = @ \ {s}] /\ UNCHANGED <<held, whole, h, down, bad>>
       ELSE IF s \notin held[Host]
       THEN UNCHANGED going /\ DecideWith(h, held[Host] \cup {s}, whole, cut, {}, FALSE, "")
       ELSE going' = [going EXCEPT ![g] = @ \ {s}] /\ DecideWith(h, held[Host], whole \cup {s}, cut, {}, FALSE, "")
    /\ HostRest /\ UNCHANGED cut

\* The host sends what a guest asks for, and only what is on or about to be.
HostSends(g, s) ==
    /\ ~over /\ g \in h.here \ cut /\ g \notin stuck /\ at[g] = "in"
    /\ s \in Window(view[g].queue) \cap Window(h.queue) \cap held[Host]
    /\ s \notin held[g] \cup coming[g]
    /\ coming' = [coming EXCEPT ![g] = @ \cup {s}]
    /\ UNCHANGED <<h, held, whole, at, view, told, down, up, going, cut, stuck, over, left, bad>>

HostEnds ==
    /\ MayEnd /\ ~over /\ over' = TRUE
    /\ down' = [g \in Guests |-> <<>>] /\ up' = [g \in Guests |-> <<>>] /\ going' = [g \in Guests |-> {}]
    /\ held' = [held EXCEPT ![Host] = Own(Host)] /\ whole' = Own(Host)
    /\ at' = [g \in Guests |-> IF at[g] = "out" THEN "out" ELSE "lost"]
    /\ UNCHANGED <<h, view, told, coming, cut, stuck, left, bad>>

-----------------------------------------------------------------------------
(* A guest.                                                                  *)

GuestRest == UNCHANGED <<h, whole, stuck, over, bad>>
Forget(g) ==    \* on leaving, whatever the way
    /\ at' = [at EXCEPT ![g] = "out"]
    /\ held' = [held EXCEPT ![g] = Own(g)]
    /\ view' = [view EXCEPT ![g] = Nothing]
    /\ told' = [told EXCEPT ![g] = 0]
    /\ down' = [down EXCEPT ![g] = <<>>]

Hear(g) ==
    /\ at[g] \in {"in", "joining"} /\ down[g] # <<>>
    /\ LET m == Head(down[g]) IN
        IF m.t = "refused" THEN Forget(g)
        ELSE /\ down' = [down EXCEPT ![g] = Tail(@)]
             /\ view' = [view EXCEPT ![g] = m.v]
             /\ at' = [at EXCEPT ![g] = "in"]
             \* What is not in the queue any more is dropped.
             /\ held' = [held EXCEPT ![g] = Own(g) \cup (@ \cap SongsIn(m.v.queue))]
             /\ UNCHANGED told
    /\ GuestRest /\ UNCHANGED <<up, coming, going, cut, left>>

GuestGets(g, s) ==
    /\ s \in coming[g]
    /\ coming' = [coming EXCEPT ![g] = @ \ {s}]
    /\ LET keep == /\ at[g] \in {"in", "lost"} \/ ~Rule("what comes after leaving is thrown away")
                   /\ s \in SongsIn(view[g].queue) \/ ~Rule("what is not in the queue any more is thrown away") \/ at[g] = "out"
       IN held' = [held EXCEPT ![g] = IF keep THEN @ \cup {s} ELSE @]
    /\ GuestRest /\ UNCHANGED <<at, view, told, down, up, going, cut, left>>

SayReady(g) ==
    /\ at[g] = "in" /\ view[g].queue # <<>>
    /\ LET e == Head(view[g].queue) IN
        /\ e.song \in held[g] /\ told[g] # e.id
        /\ told' = [told EXCEPT ![g] = e.id]
        /\ up' = [up EXCEPT ![g] = Append(@, [t |-> "ready", id |-> e.id])]
    /\ GuestRest /\ UNCHANGED <<held, at, view, down, coming, going, cut, left>>

GuestSends(g, s) ==
    /\ at[g] = "in" /\ g \notin stuck \cup cut /\ s \in Own(g)
    /\ s \in Window(view[g].queue) \ held[Host] /\ s \notin going[g]
    /\ going' = [going EXCEPT ![g] = @ \cup {s}]
    /\ GuestRest /\ UNCHANGED <<held, at, view, told, down, up, coming, cut, left>>

GuestGivesUp(g) ==
    /\ at[g] = "lost" /\ Forget(g)
    /\ GuestRest /\ UNCHANGED <<up, coming, going, cut, left>>

\* What people do. None of it can be counted on.
Ask(g, m) ==
    /\ at[g] = "in" /\ left[g].asks > 0
    /\ left' = [left EXCEPT ![g].asks = @ - 1]
    /\ up' = [up EXCEPT ![g] = Append(@, m)]
    /\ GuestRest /\ UNCHANGED <<held, at, view, told, down, coming, going, cut>>
Press(g) ==
    \/ view[g].queue # <<>> /\ Ask(g, [t |-> "skip", id |-> Head(view[g].queue).id])
    \/ Ask(g, [t |-> "playing", want |-> ~view[g].playing])
    \/ \E s \in Songs : Ask(g, [t |-> "add", song |-> s])

Join(g) ==
    /\ g \in Late /\ at[g] = "out" /\ g \notin h.here /\ ~over /\ left[g].joins > 0
    /\ left' = [left EXCEPT ![g].joins = 0]
    /\ at' = [at EXCEPT ![g] = "joining"]
    /\ up' = [up EXCEPT ![g] = <<[t |-> "hello"]>>]
    /\ GuestRest /\ UNCHANGED <<held, view, told, down, coming, going, cut>>

Leave(g) ==
    /\ g \in MayLeave /\ at[g] = "in" /\ Forget(g)
    /\ up' = [up EXCEPT ![g] = Append(@, [t |-> "bye"])]
    /\ going' = [going EXCEPT ![g] = {}]
    /\ GuestRest /\ UNCHANGED <<coming, cut, left>>

Break(g) ==     \* what was under way is gone, but for songs that are in the guest's computer already
    /\ at[g] = "in" /\ left[g].breaks > 0 /\ ~over
    /\ left' = [left EXCEPT ![g].breaks = @ - 1]
    /\ at' = [at EXCEPT ![g] = "lost"]
    /\ cut' = cut \cup {g}
    /\ down' = [down EXCEPT ![g] = <<>>] /\ up' = [up EXCEPT ![g] = <<>>] /\ going' = [going EXCEPT ![g] = {}]
    /\ GuestRest /\ UNCHANGED <<held, view, told, coming>>

Return(g) ==
    /\ at[g] = "lost" /\ ~over
    /\ at' = [at EXCEPT ![g] = "in"]
    /\ up' = [up EXCEPT ![g] = <<[t |-> "back"]>>]
    /\ told' = [told EXCEPT ![g] = IF Rule("ready is said again when back") THEN 0 ELSE @]
    /\ coming' = [coming EXCEPT ![g] = {}]
    /\ GuestRest /\ UNCHANGED <<held, view, down, going, cut, left>>

Stick(g) ==
    /\ g \in MayStick \ stuck /\ at[g] = "in" /\ stuck' = stuck \cup {g}
    /\ UNCHANGED <<h, held, whole, at, view, told, down, up, coming, going, cut, over, left, bad>>

-----------------------------------------------------------------------------
\* What the programs do by themselves, and must go on doing.
Works(g) ==
    \/ Handle(g) \/ HostNotices(g) \/ HostGivesUp(g) \/ Hear(g) \/ SayReady(g) \/ GuestGivesUp(g)
    \/ \E s \in Songs : HostGets(g, s) \/ HostSends(g, s) \/ GuestGets(g, s) \/ GuestSends(g, s)
People(g) == Press(g) \/ Join(g) \/ Leave(g) \/ Break(g) \/ Return(g) \/ Stick(g)

Next == SongEnds \/ WaitedEnough \/ HostEnds \/ \E g \in Guests : Works(g) \/ People(g)

Fair ==
    /\ WF_vars(SongEnds) /\ WF_vars(WaitedEnough)
    /\ \A g \in Guests :
        /\ WF_vars(Handle(g)) /\ WF_vars(HostNotices(g)) /\ WF_vars(HostGivesUp(g))
        /\ WF_vars(Hear(g)) /\ WF_vars(SayReady(g)) /\ WF_vars(GuestGivesUp(g))
        /\ \A s \in Songs : /\ WF_vars(HostGets(g, s)) /\ WF_vars(HostSends(g, s))
                            /\ WF_vars(GuestGets(g, s)) /\ WF_vars(GuestSends(g, s))
Spec == Init /\ [][Next]_vars /\ Fair

-----------------------------------------------------------------------------
(* What must hold.                                                           *)

\* Whoever is not in the jam has only their own songs.
OnlyOwnOutside == \A g \in Guests : at[g] \in {"out", "joining"} => held[g] = Own(g)
HostOnlyOwnAfter == over => held[Host] = Own(Host)

\* Nothing is borrowed but what is in the queue one knows of.
OnlyWhatIsQueued ==
    /\ \A g \in Guests : at[g] = "in" => held[g] \subseteq Own(g) \cup SongsIn(view[g].queue)
    /\ ~over => held[Host] \subseteq Own(Host) \cup SongsIn(h.queue)

\* No song waits in the queue whose owners have all gone. The one that is on may finish.
OwnersAreThere == ~over =>
    \A i \in 1..Len(h.queue) : OwnerIn(h.queue[i].song, Present(h)) \/ (i = 1 /\ h.started /\ h.queue[1].song \in whole)

\* What plays is there to be played.
PlaysWhatIsThere == (~over /\ h.started) => (h.queue # <<>> /\ Head(h.queue).song \in held[Host])

\* When everybody who is here is ready, it plays: nobody sits in silence for someone who is lost.
NoIdleWaiting == (~over /\ h.queue # <<>> /\ ~h.started /\ Head(h.queue).song \in held[Host]) => ~(h.here \subseteq h.ready)

\* Nobody's key press does what they did not mean, and no song starts too early or without sound.
NothingBad == bad = ""

\* The music does not hang: a song never waits for ever, whatever people do. (The queue is finite, so going from
\* one waiting song to the next for ever cannot happen.)
NeverHangs == []<>(h.queue = <<>> \/ h.started \/ over)

\* In the end everybody who is there sees what the host decided, and host and guest agree on who is there.
AllAgree == <>[](\A g \in Guests :
    /\ (~over /\ at[g] = "in") => (g \in h.here /\ view[g] = Told(h))
    /\ (~over /\ g \in h.here) => at[g] = "in")

\* When the host ends it, everybody is out, with only their own songs.
EndIsTheEnd == over ~> (\A g \in Guests : at[g] = "out" /\ held[g] = Own(g))
=============================================================================
