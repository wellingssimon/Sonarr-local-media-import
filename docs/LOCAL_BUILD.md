# Local Sonarr Build

This fork carries a small patch that skips media probing and sample detection
when Sonarr's **Analyse video files** setting is disabled.

Run this from the server:

```bash
cd /mnt/apps/Docker/Sonarr-v5-build
./scripts/build-local-media-import.sh
```

The script fetches `upstream/v5-develop`, rebases `local/no-media-probe`, builds
the production UI and Linux backend, builds the local Docker image, and recreates
only the Sonarr container.

If an upstream change conflicts with the patch, Git pauses the rebase. Resolve
the conflict, run `git rebase --continue`, then run the script again.

For an image rebuild without fetching or rebasing:

```bash
./scripts/build-local-media-import.sh --no-update
```
