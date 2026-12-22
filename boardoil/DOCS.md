# BoardOil

BoardOil stores its database, uploaded images and attachments, authentication
signing key, and any backups left by older versions in `/data`. Home Assistant
preserves this directory across restarts and includes all of it in add-on
backups.

## HTTPS through another add-on

This is the default and recommended setup.

1. Leave port `5000` disabled on the **Network** tab.
2. Leave `allow_insecure_cookies` disabled on the **Configuration** tab.
3. In your TLS reverse proxy, forward the public BoardOil hostname to:

   ```text
   http://<boardoil hostname>:5000
   ```

   Replace <boardoil hostname> with the hostname listed on the app info screen. Enable
   WebSocket support and preserve the original host and protocol headers.
4. Open the public HTTPS URL and complete BoardOil's initial administrator
   setup.
5. In BoardOil's **System admin > Configuration**, set **MCP public base URL** to the
   public HTTPS origin, for example `https://boardoil.example.com`.

Only the reverse proxy needs a host port. BoardOil port `5000` remains confined
to the Supervisor network.

## Direct HTTP access

Use direct HTTP only on a trusted network.

1. Assign a host port to container port `5000` on the **Network** tab.
2. Enable `allow_insecure_cookies` on the **Configuration** tab.
3. Restart the add-on.
4. Open `http://<home-assistant-host>:<assigned-port>`.

Do not enable `allow_insecure_cookies` when BoardOil is available exclusively
through HTTPS.

## Backups

Before upgrading, take a Home Assistant backup that includes BoardOil and note
the installed version. Home Assistant stops BoardOil during the backup so the
SQLite database is not being written to. The backup includes the complete
`/data` directory:

- `boardoil.db`
- `images/`
- `attachments/`
- `boardoil-auth-signing-key`
- `backups/`, if present from an earlier version

Starting with 1.11.0, BoardOil no longer creates automatic pre-migration
database backups. Any copies in `backups/` are historical and contain only the
database. They do not replace a Home Assistant backup taken before upgrading.

To roll back, stop BoardOil and restore the complete add-on data from the
pre-upgrade Home Assistant backup. Start the BoardOil version that was running
when the backup was taken. Do not start an older version against the migrated
database or restore the database without its matching images, attachments, and
signing key.
