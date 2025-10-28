# GitKeeper - Build Instructions

## Project Overview

GitKeeper is an automated git repository backup system with Discord notifications. It's designed to be a public, user-friendly tool that anyone can clone and install on their own repositories.

## Target Audience

- Developers who want automatic backups of their work
- Note-takers using git-based systems (Obsidian, Notion, etc.)
- Anyone who forgets to commit regularly
- Users who want Discord notifications for their git activity

## Core Features

### 1. Automatic Commits
- Runs on a configurable interval (default: 8 hours)
- Checks for changes before committing
- Only commits if changes are detected
- Auto-pushes to remote (GitHub/GitLab/etc.)

### 2. Discord Notifications
- ℹ️ Blue: No changes to commit
- ✅ Green: Successful commit + push
- ⚠️ Yellow: Commit succeeded but push failed
- ❌ Red: Commit failed
- Includes commit message and status details

### 3. Time Verification
- Verifies system time against Google servers
- Works without NTP (uses HTTP headers)
- Warns if system time is off by more than 5 minutes
- Adds warning tag to commits if time is inaccurate

### 4. Update-Resistant
- Uses systemd user services (not root)
- Services stored in user home directory
- Survives system updates and reboots
- Continues running after logout (with loginctl linger)

### 5. User-Friendly Installation
- Single command installation
- Automatic systemd service creation
- Automatic service enablement and start
- Configurable interval via environment variable

## Project Structure

```
GitKeeper/
├── README.md                 # Main documentation (user-facing)
├── LICENSE                   # License file (MIT recommended)
├── install.sh               # Main installation script
├── gitkeeper.sh             # Core auto-commit script
├── .gitignore               # Ignore webhook config
└── examples/
    └── .discord-webhook.example  # Example webhook config file
```

## File Specifications

### 1. README.md

**Purpose:** Main user-facing documentation

**Must Include:**
- Project description and features
- Quick start guide (3-4 commands max)
- Prerequisites (git, curl, systemd, ssh keys)
- Discord webhook setup instructions with screenshots/steps
- Installation instructions
- Configuration options (changing interval)
- Usage examples (viewing logs, checking status)
- Troubleshooting section
- Uninstallation instructions
- Security notes
- Contributing/License info

**Tone:** Friendly, clear, beginner-friendly

### 2. install.sh

**Purpose:** One-command installation script

**Requirements:**
- Detect if running inside a git repository (exit if not)
- Prompt user for Discord webhook URL
  - Validate URL format (starts with https://discord.com/api/webhooks/)
  - Allow skipping (can add later manually)
  - Save to `.discord-webhook` file
- Copy `gitkeeper.sh` to repository root
- Make `gitkeeper.sh` executable
- Detect user's home directory and username automatically
- Create systemd service file at `~/.config/systemd/user/gitkeeper-{reponame}.service`
  - Use repository name in service name to allow multiple instances
  - Set correct paths (WorkingDirectory, ExecStart, HOME, GIT_SSH_COMMAND)
  - Use proper SSH key path (detect id_ed25519, id_rsa, etc.)
- Reload systemd daemon
- Enable service (auto-start on boot)
- Enable loginctl linger for user
- Start the service
- Show success message with:
  - Service name
  - How to check status
  - How to view logs
  - Reminder to add `.discord-webhook` to .gitignore

**Support for custom interval:**
```bash
INTERVAL_HOURS=4 ./install.sh
```

**Error handling:**
- Check if systemd is available
- Check if git is installed
- Check if curl is installed
- Check if in git repository
- Check if service already exists (offer to reinstall)
- Verify Discord webhook URL format

**User Experience:**
- Show progress messages (spinner/dots optional but nice)
- Use colors if available (green for success, yellow for warnings)
- Ask for confirmation before overwriting existing installation
- Provide clear next steps

### 3. gitkeeper.sh

**Purpose:** Core auto-commit daemon script

**Based on:** `/home/gnut/Documents/gnutNotes/auto-commit.sh`

**Key Differences from Source:**
- Should NOT have hardcoded paths
- Use `$(pwd)` or `$PWD` for REPO_DIR
- Configurable INTERVAL_HOURS at top of file
- Load Discord webhook from `.discord-webhook` file in repo
- Gracefully handle missing webhook (just log, don't notify)

**Structure:**
```bash
#!/bin/bash

# Configuration
REPO_DIR="$(pwd)"
LOG_FILE="$REPO_DIR/.gitkeeper.log"
STATE_FILE="$REPO_DIR/.gitkeeper.state"
WEBHOOK_FILE="$REPO_DIR/.discord-webhook"
INTERVAL_HOURS=8  # User can edit this
INTERVAL_SECONDS=$((INTERVAL_HOURS * 3600))

# Load Discord webhook URL
DISCORD_WEBHOOK=""
if [ -f "$WEBHOOK_FILE" ]; then
    DISCORD_WEBHOOK=$(cat "$WEBHOOK_FILE" | tr -d '\n\r')
fi

# Functions:
# - log()
# - send_discord_notification()
# - verify_time()
# - has_changes()
# - do_commit()
# - main()
```

**Functions to include:**
1. `log()` - Log to .gitkeeper.log with timestamp
2. `send_discord_notification()` - Send Discord embed notifications
3. `verify_time()` - Verify system time against Google
4. `has_changes()` - Check if there are uncommitted changes
5. `do_commit()` - Perform commit, push, and notify
6. `main()` - Main loop with infinite while true

**Commit message format:**
```
Auto-commit: 2025-10-28 12:34:56
```

With optional time warning:
```
Auto-commit: 2025-10-28 12:34:56 [WARNING: Time may be inaccurate]
```

**Discord notification scenarios:**
1. No changes: Blue (7506394), includes "Next check in X hours"
2. Success: Green (5763719), includes commit message
3. Push failed: Yellow (16776960), warns user
4. Commit failed: Red (15548997), directs to logs

**Error handling:**
- Continue running even if commit fails
- Continue running if push fails
- Log all errors
- Don't crash the daemon

### 4. .gitignore

**Purpose:** Prevent sensitive files from being committed

**Contents:**
```
# GitKeeper logs and state
.gitkeeper.log
.gitkeeper.state

# Discord webhook (sensitive)
.discord-webhook
```

### 5. examples/.discord-webhook.example

**Purpose:** Show users the format

**Contents:**
```
https://discord.com/api/webhooks/YOUR_WEBHOOK_ID/YOUR_WEBHOOK_TOKEN
```

### 6. LICENSE

**Recommendation:** MIT License (permissive, widely used)

Allows users to:
- Use commercially
- Modify
- Distribute
- Private use

Only requires:
- License and copyright notice

## User Installation Flow

The ideal user experience should be:

```bash
# 1. Clone GitKeeper
git clone https://github.com/yourusername/GitKeeper.git
cd GitKeeper

# 2. Copy to their repository
cd /path/to/their/repo

# 3. Copy installation script
cp /path/to/GitKeeper/install.sh .
cp /path/to/GitKeeper/gitkeeper.sh .

# 4. Run installer
./install.sh

# During installation:
# - Prompted for Discord webhook URL
# - Can paste webhook or skip
# - Automatic setup completes
# - Service starts automatically

# Done! They're now getting Discord notifications
```

**Even simpler alternative (if you want):**
```bash
cd /path/to/their/repo
curl -sSL https://raw.githubusercontent.com/user/GitKeeper/main/install.sh | bash
```

## Discord Webhook Setup Instructions

**For README.md, include these steps:**

### Creating a Discord Webhook

1. Open Discord and go to the server where you want notifications
2. Right-click the channel → **Edit Channel** (or click gear icon)
3. Go to **Integrations** → **Webhooks**
4. Click **Create Webhook** (or **New Webhook**)
5. Give it a name (e.g., "GitKeeper")
6. Optionally set an avatar/icon
7. Click **Copy Webhook URL**
8. Save it somewhere safe

The URL will look like:
```
https://discord.com/api/webhooks/1234567890/abcdefghijklmnopqrstuvwxyz...
```

### Adding Webhook to GitKeeper

**Option 1: During installation**
- Paste when prompted

**Option 2: After installation**
```bash
echo "YOUR_WEBHOOK_URL" > .discord-webhook
systemctl --user restart gitkeeper-{reponame}.service
```

## Technical Requirements

### System Requirements
- Linux with systemd (most modern distros)
- Git 2.x or higher
- curl (for HTTP requests)
- bash 4.x or higher

### Authentication Requirements
- SSH key setup for GitHub/GitLab (recommended)
  - OR -
- HTTPS with credential caching

### Service Requirements
- systemd user services support
- loginctl linger capability (usually available)

## Installation Script Details

### Service File Template

The install.sh should generate a service file like:

```ini
[Unit]
Description=GitKeeper Auto-Commit Service for {REPO_NAME}
Documentation=https://github.com/yourusername/GitKeeper
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart={REPO_PATH}/gitkeeper.sh
Restart=always
RestartSec=60
StandardOutput=journal
StandardError=journal

# Security settings
PrivateTmp=yes
NoNewPrivileges=yes

# Environment
Environment="PATH=/usr/local/bin:/usr/bin:/bin"
Environment="HOME={USER_HOME}"
Environment="GIT_SSH_COMMAND=ssh -i {SSH_KEY_PATH} -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -F /dev/null"
WorkingDirectory={REPO_PATH}

[Install]
WantedBy=default.target
```

**Variables to replace:**
- `{REPO_NAME}` - Git repository name (from git remote or directory name)
- `{REPO_PATH}` - Absolute path to repository
- `{USER_HOME}` - User's home directory ($HOME)
- `{SSH_KEY_PATH}` - Path to SSH key (detect id_ed25519, id_rsa, etc.)

### SSH Key Detection Logic

```bash
# Try to find SSH key in order of preference
if [ -f "$HOME/.ssh/id_ed25519" ]; then
    SSH_KEY="$HOME/.ssh/id_ed25519"
elif [ -f "$HOME/.ssh/id_rsa" ]; then
    SSH_KEY="$HOME/.ssh/id_rsa"
else
    echo "WARNING: No SSH key found. HTTPS authentication will be used."
    SSH_KEY=""
fi
```

## Testing Checklist

Before releasing, test:

- [ ] Fresh installation on clean system
- [ ] Installation in repository with spaces in path
- [ ] Installation without Discord webhook
- [ ] Adding Discord webhook after installation
- [ ] Changing interval hours (edit script + restart)
- [ ] Service survives system reboot
- [ ] Service survives logout (with linger enabled)
- [ ] Time verification works
- [ ] Time verification warns when system time is off
- [ ] All 4 notification types work correctly
- [ ] Push failure scenario (disconnect network)
- [ ] Commit failure scenario (break git config)
- [ ] Multiple repositories can run simultaneously
- [ ] Uninstallation removes all traces
- [ ] Logs are readable and helpful
- [ ] Works with both SSH and HTTPS git remotes

## Edge Cases to Handle

1. **No git remote configured**
   - Warn user but allow local commits
   - Skip push step

2. **Multiple remotes**
   - Try 'origin' first
   - Fall back to first remote

3. **Detached HEAD state**
   - Warn user in logs
   - Try to commit anyway

4. **Large repositories**
   - git operations might be slow
   - Consider timeout handling

5. **Permission issues**
   - Check write permissions on repo
   - Check SSH key permissions (should be 600)

6. **Network issues**
   - Time verification might fail (handle gracefully)
   - Push might fail (queue for next run)

7. **Service name conflicts**
   - Check if service already exists
   - Offer to reinstall/update

## Security Considerations

### For README.md:

**Important Security Notes:**

1. **Discord Webhook URL is sensitive**
   - Anyone with the URL can post to your channel
   - Never commit `.discord-webhook` to git
   - Already in `.gitignore` by default

2. **SSH Key Permissions**
   - Ensure your SSH key has correct permissions: `chmod 600 ~/.ssh/id_ed25519`
   - Service will use your existing SSH key

3. **Service Runs as Your User**
   - Not root, runs with your permissions
   - Can only access what you can access

4. **Logs May Contain Sensitive Info**
   - `.gitkeeper.log` contains file paths and commit messages
   - Review before sharing logs

5. **Public Repositories**
   - Be careful with auto-committing to public repos
   - May expose work-in-progress or sensitive data

## Documentation Style Guide

### Tone
- Friendly and approachable
- Clear and concise
- Assume minimal technical knowledge
- Use examples liberally

### Formatting
- Use emoji sparingly but effectively
- Code blocks for all commands
- Bold for important warnings
- Bullet points for lists
- Headers for clear sections

### Examples to Include
- Basic installation
- Custom interval installation
- Checking service status
- Viewing logs
- Stopping/starting service
- Changing interval after installation
- Troubleshooting common issues

## Future Enhancement Ideas
(Not for initial release, but document for later)

- Web dashboard for viewing commit history
- Email notifications in addition to Discord
- Slack/Telegram/other platform support
- GUI configuration tool
- Backup rotation (keep last N commits)
- Selective file exclusion
- Branch-specific auto-commits
- Conflict resolution strategies
- Docker container version
- Windows/macOS support (different from systemd)

## Release Checklist

Before making the repo public:

- [ ] All files created and tested
- [ ] README.md is comprehensive and clear
- [ ] LICENSE file added (MIT recommended)
- [ ] .gitignore prevents committing sensitive files
- [ ] Examples directory has sample webhook file
- [ ] Installation tested on fresh Linux system
- [ ] All features work as documented
- [ ] Error messages are helpful
- [ ] No hardcoded paths or usernames
- [ ] No sensitive information in code
- [ ] Git repository initialized
- [ ] Initial commit with all files
- [ ] GitHub repository created
- [ ] Code pushed to GitHub
- [ ] GitHub README renders correctly
- [ ] Optional: Add topics/tags on GitHub (git, automation, discord, backup)
- [ ] Optional: Add screenshot of Discord notifications to README
- [ ] Optional: Create GitHub release with version tag

## Success Criteria

The project is successful when:

1. A non-technical user can follow README and get it working in < 5 minutes
2. Installation is literally just running `./install.sh`
3. Discord notifications work immediately after setup
4. Service runs reliably for weeks without intervention
5. Troubleshooting section helps users solve their own problems
6. Code is clean enough that others can contribute improvements

## Notes from Original Implementation

**Source:** `/home/gnut/Documents/gnutNotes/auto-commit.sh`

**Working features to preserve:**
- Time verification against Google (lines 64-103)
- Discord embed formatting with colors (lines 25-62)
- Change detection logic (lines 106-116)
- Commit and push logic (lines 118-187)
- Infinite loop daemon pattern (lines 196-223)
- Logging with timestamps (lines 20-23)
- State file for tracking last run (line 217)

**Things to change:**
- Remove hardcoded paths: `/home/gnut/Documents/gnutNotes`
- Use relative paths or PWD
- Make interval easily configurable
- Better error messages for users
- Service name based on repo name not "gnutnotes"

## Implementation Order

Suggested order for building:

1. **Start with gitkeeper.sh** - Core functionality
   - Copy from auto-commit.sh
   - Remove hardcoded paths
   - Test manually in a test repo

2. **Create install.sh** - Installation automation
   - Start simple (copy files, make executable)
   - Add systemd service generation
   - Add webhook prompt
   - Add error handling

3. **Write README.md** - User documentation
   - Write as if user knows nothing
   - Add Discord webhook instructions
   - Include troubleshooting

4. **Add supporting files**
   - .gitignore
   - LICENSE
   - examples/

5. **Test everything** - Try fresh installation

6. **Polish** - Improve error messages, add colors, etc.

---

## Ready to Build!

You now have comprehensive instructions for building GitKeeper. Open a new Claude Code instance in the `~/Documents/GitKeeper` directory and reference this file.

**First task in new instance should be:**
"Read BUILD_INSTRUCTIONS.md and create GitKeeper based on the specifications. Start with gitkeeper.sh, then install.sh, then README.md, then supporting files."
