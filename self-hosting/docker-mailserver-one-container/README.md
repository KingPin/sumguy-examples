# docker-mailserver with Rspamd

A single-container mail server (Postfix, Dovecot, Rspamd) set up for one domain, plus a smoke test that checks the four things that go wrong first: submission, sender spoofing, open relay, and spam filtering.

Companion to the article: https://sumguy.com/docker-mailserver-one-container/

## Files

```text
compose.yaml     DMS 18.1.3, ports 25/465/587/993, Certbot certs mounted read-only
mailserver.env   Rspamd with greylisting, SPOOF_PROTECTION=1, Fail2Ban on
smoke-test.sh    runs swaks inside the container against its own ports
```

## Prerequisites and tested versions

- A VPS or host where outbound and inbound port 25 are open, and where you can set a PTR (reverse DNS) record
- DNS you control: A + MX for `mail.example.com`, then SPF, DKIM, DMARC TXT records
- Docker Engine with Compose v2
- A Let's Encrypt certificate for `mail.example.com` in `./docker-data/certbot/certs/` (see the DMS SSL docs for the Certbot one-liner)

Tested 2027-01-02 with `ghcr.io/docker-mailserver/docker-mailserver:18.1.3` (Debian 13, Postfix 3.10.13, Dovecot 2.4.1, Rspamd 4.3.0) on Docker 29.10.2, in a throwaway local container on a test domain. The test run used `SSL_TYPE=manual` with a self-signed certificate instead of Let's Encrypt, and no real DNS, so external delivery, DKIM verification by a remote server and the Certbot path were not tested. Fail2Ban was enabled and started; no ban was triggered.

## How to run

1. Replace `mail.example.com` and `example.com` in both files with your names.
2. Get a certificate into `./docker-data/certbot/certs/`. Do this before the first start, or DMS panics.
3. Start it. You have 120 seconds to create the first account. After that DMS shuts down, and `restart: always` brings it back with a fresh countdown:

   ```bash
   docker compose up -d
   docker exec -it mailserver setup email add you@example.com
   docker exec mailserver setup alias add postmaster@example.com you@example.com
   ```

4. Once the container is healthy, generate DKIM keys and publish the printed TXT record as `mail._domainkey.example.com`:

   ```bash
   docker exec mailserver setup config dkim
   ```

5. Run the smoke test with a second account as the target:

   ```bash
   docker exec -it mailserver setup email add test@example.com
   ./smoke-test.sh you@example.com 'your-password' test@example.com
   ```

Expected output: `250 ... queued`, `553 ... not owned by user`, `554 ... Relay access denied`, `554 ... Gtube pattern`.
