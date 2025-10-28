# Reference Files for GitKeeper Development

These are the working source files from the original gnutNotes implementation that should be used as reference when building GitKeeper.

## Source Files

### 1. Working Auto-Commit Script
**Location:** `/home/gnut/Documents/gnutNotes/auto-commit.sh`

**What to extract:**
- Time verification function (verify_time)
- Discord notification function (send_discord_notification)
- Change detection logic (has_changes)
- Commit and push logic (do_commit)
- Main daemon loop (main)
- Logging function (log)

**What to change:**
- Remove hardcoded path: `/home/gnut/Documents/gnutNotes`
- Replace with: `$(pwd)` or make configurable
- Change log file names from `.auto-commit.log` to `.gitkeeper.log`
- Change state file from `.auto-commit.state` to `.gitkeeper.state`

### 2. Working Installation Script
**Location:** `/home/gnut/Documents/gnutNotes/install-autocommit.sh`

**What to extract:**
- Systemd service file generation logic
- SSH key detection
- Path detection and replacement
- Service enabling and starting commands
- User home directory detection

**What to change:**
- Add Discord webhook prompt
- Add webhook URL validation
- Change service name from `gnutnotes-autocommit` to `gitkeeper-{reponame}`
- Add check for existing service
- Better user feedback messages

### 3. Working README
**Location:** `/home/gnut/Documents/gnutNotes/README.md`

**What to extract:**
- Service management commands
- Troubleshooting section structure
- Features list format
- Usage examples

**What to add:**
- Discord webhook setup instructions (with steps)
- More beginner-friendly language
- Discord notification examples
- Screenshots (optional but nice)

### 4. Discord Webhook Configuration
**Location:** `/home/gnut/Documents/gnutNotes/.discord-webhook`

**Contains:** Working Discord webhook URL (don't copy, just use as format reference)

### 5. Working .gitignore
**Location:** `/home/gnut/Documents/gnutNotes/.gitignore`

**What to copy:**
```
# Auto-commit logs and state
.gitkeeper.log
.gitkeeper.state

# Discord webhook (sensitive)
.discord-webhook
```

## Quick Command to View Source Files

```bash
# View the working auto-commit script
cat /home/gnut/Documents/gnutNotes/auto-commit.sh

# View the working install script
cat /home/gnut/Documents/gnutNotes/install-autocommit.sh

# View the working README
cat /home/gnut/Documents/gnutNotes/README.md

# View the webhook file format
cat /home/gnut/Documents/gnutNotes/.discord-webhook

# View gitignore
cat /home/gnut/Documents/gnutNotes/.gitignore
```

## Testing the Current Implementation

The current gnutNotes implementation is working and running:

```bash
# Check service status
systemctl --user status gnutnotes-autocommit.service

# View logs
tail -f /home/gnut/Documents/gnutNotes/.auto-commit.log

# Test Discord notification
# (Already tested and working)
```

## Development Notes

- The gnutNotes implementation is production-ready and tested
- Discord notifications are working and verified
- Time verification is working
- Service is running reliably
- Use this as the "gold standard" reference

## Key Differences for GitKeeper

1. **Portability**: No hardcoded paths
2. **User-friendly**: Better prompts and messages
3. **Webhook setup**: Interactive during installation
4. **Multi-repo support**: Service name includes repo name
5. **Documentation**: More beginner-friendly
6. **Examples**: Include example files for users
