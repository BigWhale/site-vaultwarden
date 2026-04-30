# Vaultwarden

Very quicke self-hosted password manager

## Layout

```
/srv/sites/vaultwarden/
├── docker-compose.yml     # the stack
├── env.sample             # template for .env (committed)
├── data/                  # vaultwarden runtime state — the vault lives here
└── scripts/
    ├── backup.sh          # rsync data/ to some NAS
    └── restore.sh         # pull from said NAS, overwrite data/
```

## First-time setup

### 0. Generate the admin token

Clone this somewhere. I have it in `/srv/sites/vaultwarden/`.

### 1. Generate the admin token

```bash
docker run --rm -it vaultwarden/server /vaultwarden hash
```

Type a strong password twice. Copy the entire `$argon2id$...` line.
Remember the password.

### 2. Create `.env` from `env.sample`

Copy the secret values in. **Important**: argon2 hashes contain `$` characters
that break Compose's interpolation. Use single quotes for key=value pairs. The
plaintext password is what you type at `/admin`, never the hash.

```bash
chmod 600 .env
```

### 3. Cloudflare Tunnel

1. Create tunnel `vaultwarden`, copy the token into `.env` as `CLOUDFLARE_TUNNEL_TOKEN`
2. Public Hostname: `vault.example.com` → `HTTP` → `vaultwarden:80`
3. DNS record is created automatically

### 4. Boot it

```bash
docker compose up -d
docker compose logs -f vaultwarden
```

Browse to https://vault.example.com, register your account, register family
accounts, set up the Organization and Collections.

### 5. Lock it down

After everyone is registered:

- Edit `.env`: `SIGNUPS_ALLOWED=false`
- `docker compose up -d` to apply
- In the web vault, Organization → Policies → require 2FA
- Each user enables TOTP 2FA (not email-only — see notes below)
- Configure Emergency Access between primary users

## Backup

See scripts/backup.sh. Script will simply stop the service, rsync data
to a NAS, then start the service. Put it in cron or somenthing. You will
survive the 5 second donwntime when you're sleeping.

## Restore

It is manual.

```bash
sudo /srv/sites/vw/scripts/restore.sh
```

Prompts for confirmation (type `restore`), stops the container, moves current
`data/` to `data.before-restore-<timestamp>` as a safety copy, pulls from
Synology, starts the container. Verify by logging in at the public URL.

## Security notes

- Master passwords are end-to-end encrypted; the server only stores ciphertext.
  Even a full server compromise doesn't directly leak credentials — but the
  encrypted blob can be brute-forced offline against weak master passwords.
  **Master passwords must be strong**, especially because the server is
  publicly reachable via Cloudflare.
- Admin token is argon2-hashed in `.env`. The `/admin` panel itself is
  exposed at the same URL — consider putting Cloudflare Access in front of
  `/admin` if you want a second layer.
- 2FA is enforced via Organization policy, not just recommended. New family
  members must enable TOTP before they can use the org's shared collections.
- The Cloudflare Tunnel means no inbound ports are open on your server or the
  router. The attack surface is whatever Vaultwarden itself exposes plus
  whatever Cloudflare's edge is doing.

