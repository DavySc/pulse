# A jam over your own server

At home a jam goes straight from one computer to the other. Between homes, or from a network that only lets web traffic
out, it can go over a small server of your own. Everybody connects *to* the server, so no router or firewall has to be
opened.

```
pulse ── https, port 443 ──> web server ──> pulse-relay <── web server <── https ── pulse
  └───────── encrypted from guest to host, unreadable for the server without the code ──────────┘
```

## What it needs

- A Linux server (x86-64, glibc 2.34 or later: Ubuntu 22.04, Debian 12 and newer) that you may administer.
- A web server on it with a name and a certificate, such as nginx or Caddy. Below, `jam.example.org` stands for that name.
- Traffic: up to about 2.7 GB an hour for four people when everything has to be sent.

## Setting it up

1. Copy `pulse-relay` and `pulse-relay.service` to the server, and there:

   ```bash
   sudo install -m 755 pulse-relay /usr/local/bin/pulse-relay
   ```

2. Make a password. It is needed to *start* a jam over this server, not to join one:

   ```bash
   sudo sh -c 'umask 077; echo "PULSE_RELAY_PASSWORD=$(openssl rand -hex 16)" > /etc/pulse-relay.env; cat /etc/pulse-relay.env'
   ```

   It shows the password once. Write it down.

3. Start the relay, now and whenever the server starts:

   ```bash
   sudo install -m 644 pulse-relay.service /etc/systemd/system/ && sudo systemctl enable --now pulse-relay && systemctl status pulse-relay --no-pager
   ```

   It should say `active (running)`. It only listens on the server itself, port 7858.

4. Tell the web server about it, and then let it look at its settings again.

   **nginx:** put this inside the `server { ... }` with `listen 443` and your name. It is `server/nginx.conf`.

   ```nginx
   location = /pulse {
       proxy_pass http://127.0.0.1:7858;
       proxy_http_version 1.1;
       proxy_set_header Upgrade $http_upgrade;
       proxy_set_header Connection "upgrade";
       proxy_set_header Host $host;
       proxy_buffering off;
       access_log off;
   }
   ```

   ```bash
   sudo nginx -t && sudo systemctl reload nginx
   ```

   **Caddy:** one line inside the block of your name.

   ```
   reverse_proxy /pulse 127.0.0.1:7858
   ```

   ```bash
   sudo systemctl reload caddy
   ```

5. See whether it answers. This should say `404`: the relay talks to pulse and not to browsers.

   ```bash
   curl -s -o /dev/null -w '%{http_code}\n' https://jam.example.org/pulse
   ```

   A 404 also comes from a web server that does not know about the relay. Then pulse says "there is no relay for pulse at
   that address". A 502 means that the relay is not running.

## Using it

```bash
pulse --online --server jam.example.org    # the first time: asks for the password, and keeps both
pulse --online                             # from then on
pulse --join PULSE-...                     # for the others: the code says where to go
```

The name and the password are kept in `%LOCALAPPDATA%\pulse\server.txt`, readable for whoever uses that Windows account.
Start jams from your own computer, and only join from one that others manage.

## Who can see what

**Do not send the code by work mail or in a work chat.** Whoever has the code *and* is in between can pose as the host
and read along. A company that opens web traffic and finds the code in a work chat has both. The same goes for whoever
runs the server, if they have the code. Tell it by phone, or in a private chat on another device.

- **The server and whoever rents it out:** which addresses connect, when, and how much. Not who takes part, not a title
  and not the music, as long as they do not have the code: its secret is the key.
- **A company that opens the encryption of web traffic on its own laptops:** the same as the server, and the password
  of the relay if a jam is *started* there. Programs on the laptop itself can see more. pulse uses the ordinary way
  out and does not get around a block. Ask whether it is allowed.
- **Whoever has the code** can knock. The host still has to let them in.

The encryption inside is the Noise protocol (NNpsk0, X25519, AES-256-GCM, SHA-256) with the cryptography of Windows. It
gives what a test vector of others says it should. **Nobody who does this for a living has looked at it.**

## Limits

- A jam ends for a guest when the server or the connection goes. Those at home can start one with `--jam`.
- There is no support for a web proxy with an address of its own yet, as some companies have.
- At most 8 jams at once, and 50 GB a day: `PULSE_RELAY_DAILY_GB` in `/etc/pulse-relay.env` changes that, 0 is no limit.
  50 GB a day can come to 1.5 TB a month: set it to what your server includes, and restart `pulse-relay`.
- A stranger can keep all of its lines busy, and then no new jam can start. Nothing leaks by that. A limit for each
  address in the web server helps.
