# GitKeeper

**Automated git repository backup system with Discord notifications**

Never lose your work again! GitKeeper automatically commits and pushes your changes to GitHub/GitLab on a regular schedule, with real-time Discord notifications keeping you informed.

## Features

- **Automatic Commits**: Commits changes on a configurable schedule (default: every 8 hours)
- **Smart Detection**: Only commits when there are actual changes
- **Auto-Push**: Automatically pushes to your remote repository
- **Discord Notifications**: Get notified about every commit, push, or error
  - ℹ️ Blue: No changes to commit
  - ✅ Green: Successful commit & push
  - ⚠️ Yellow: Commit succeeded but push failed
  - ❌ Red: Commit failed
- **Time Verification**: Verifies system time against Google servers (works without NTP)
- **Update-Resistant**: Uses systemd user services that survive system updates and reboots
- **Multi-Repository Support**: Run GitKeeper on multiple repositories simultaneously
- **Detailed Logging**: All operations logged for troubleshooting

## Quick Start

```bash
# 1. Navigate to your repository
cd /path/to/your/repo

# 2. Copy GitKeeper files
cp /path/to/GitKeeper/install.sh .
cp /path/to/GitKeeper/gitkeeper.sh .

# 3. Run the installer
./install.sh

# 4. Follow the prompts (optional Discord webhook)

# Done! GitKeeper is now running.
```

## Prerequisites

Before installing GitKeeper, ensure you have:

- **Linux with systemd** (most modern distributions: Ubuntu, Debian, Arch, Fedora, etc.)
- **Git 2.x or higher** (`git --version`)
- **curl** (`curl --version`)
- **SSH keys configured** for GitHub/GitLab (or HTTPS credentials cached)
- **Internet connection** for pushing to remote

### Setting Up SSH Keys (if needed)

If you haven't set up SSH keys for GitHub/GitLab:

```bash
# Generate SSH key
ssh-keygen -t ed25519 -C "your_email@example.com"

# Copy public key
cat ~/.ssh/id_ed25519.pub

# Add to GitHub: Settings → SSH and GPG keys → New SSH key
# Add to GitLab: Preferences → SSH Keys → Add new key
```

## Discord Webhook Setup

Discord webhooks allow GitKeeper to send notifications to your Discord channel.

### Creating a Discord Webhook

1. Open **Discord** and navigate to your server
2. Right-click the channel where you want notifications → **Edit Channel**
3. Go to **Integrations** → **Webhooks**
4. Click **Create Webhook** (or **New Webhook**)
5. Give it a name (e.g., "GitKeeper")
6. Optionally set a custom avatar
7. Click **Copy Webhook URL**
8. Save it somewhere safe

The webhook URL will look like:
```
https://discord.com/api/webhooks/1234567890/abcdefghijklmnopqrstuvwxyz...
```

### Adding Webhook to GitKeeper

**Option 1: During Installation**
- Paste the webhook URL when prompted by `install.sh`

**Option 2: After Installation**
```bash
# Create .discord-webhook file in your repository
echo "YOUR_WEBHOOK_URL" > .discord-webhook

# Restart the service
systemctl --user restart gitkeeper-{reponame}.service
```

**Option 3: Skip Notifications**
- Press Enter when prompted during installation
- GitKeeper will work without notifications

## Installation

### Automatic Installation (Recommended)

```bash
# Navigate to your repository
cd /path/to/your/repo

# Copy installation files
cp /path/to/GitKeeper/install.sh .
cp /path/to/GitKeeper/gitkeeper.sh .

# Run installer
./install.sh
```

### Custom Interval Installation

To use a different commit interval (e.g., 4 hours instead of 8):

```bash
INTERVAL_HOURS=4 ./install.sh
```

### What the Installer Does

The installer will:
1. Verify all prerequisites are met
2. Prompt for Discord webhook URL (optional)
3. Make `gitkeeper.sh` executable
4. Create a systemd user service
5. Enable the service to start on boot
6. Enable user linger (keeps running after logout)
7. Start the service immediately

## Usage

### Service Management

```bash
# Check if GitKeeper is running
systemctl --user status gitkeeper-{reponame}.service

# View real-time logs
tail -f .gitkeeper.log

# View systemd journal logs
journalctl --user -u gitkeeper-{reponame}.service -f

# Stop GitKeeper
systemctl --user stop gitkeeper-{reponame}.service

# Start GitKeeper
systemctl --user start gitkeeper-{reponame}.service

# Restart GitKeeper
systemctl --user restart gitkeeper-{reponame}.service

# Disable auto-start on boot
systemctl --user disable gitkeeper-{reponame}.service

# Re-enable auto-start
systemctl --user enable gitkeeper-{reponame}.service
```

Replace `{reponame}` with your repository name (e.g., `gitkeeper-myproject.service`).

### Changing the Commit Interval

**Method 1: Edit the script**

1. Open `gitkeeper.sh` in your repository
2. Change the line: `INTERVAL_HOURS=8` to your desired interval
3. Restart the service:
   ```bash
   systemctl --user restart gitkeeper-{reponame}.service
   ```

**Method 2: Edit the service file**

1. Edit: `~/.config/systemd/user/gitkeeper-{reponame}.service`
2. Change the `Environment="INTERVAL_HOURS=8"` line
3. Reload and restart:
   ```bash
   systemctl --user daemon-reload
   systemctl --user restart gitkeeper-{reponame}.service
   ```

### Viewing Logs

GitKeeper maintains detailed logs:

```bash
# Application log (most useful for troubleshooting)
tail -f .gitkeeper.log

# Last 50 lines
tail -50 .gitkeeper.log

# Systemd service log
journalctl --user -u gitkeeper-{reponame}.service -n 100
```

## Configuration Files

- **`gitkeeper.sh`** - Main script (edit `INTERVAL_HOURS` here)
- **`.discord-webhook`** - Your Discord webhook URL (keep secret!)
- **`.gitkeeper.log`** - Operation logs (auto-generated)
- **`.gitkeeper.state`** - Last run timestamp (auto-generated)
- **`~/.config/systemd/user/gitkeeper-{reponame}.service`** - Systemd service file

## Troubleshooting

### Service Won't Start

Check the service status:
```bash
systemctl --user status gitkeeper-{reponame}.service
journalctl --user -u gitkeeper-{reponame}.service -n 50
```

Common issues:
- Not in a git repository
- Missing git, curl, or systemctl
- Permission issues with `gitkeeper.sh`

### Push Failures

If commits succeed but pushes fail:

**SSH Authentication Issues:**
```bash
# Test SSH connection
ssh -T git@github.com
# or
ssh -T git@gitlab.com

# Check SSH key permissions (should be 600)
chmod 600 ~/.ssh/id_ed25519
```

**HTTPS Authentication:**
```bash
# Cache credentials
git config --global credential.helper store

# Then do a manual push to save credentials
git push
```

**Check logs:**
```bash
tail -50 .gitkeeper.log
```

### Service Stops After Logout

Enable user linger:
```bash
loginctl enable-linger $USER
```

Verify it's enabled:
```bash
loginctl show-user $USER | grep Linger
```

### Discord Notifications Not Working

1. **Check webhook file exists:**
   ```bash
   cat .discord-webhook
   ```

2. **Verify webhook URL format:**
   - Should start with `https://discord.com/api/webhooks/`

3. **Test webhook manually:**
   ```bash
   curl -H "Content-Type: application/json" \
        -d '{"content": "Test message"}' \
        YOUR_WEBHOOK_URL
   ```

4. **Check logs:**
   ```bash
   grep -i discord .gitkeeper.log
   ```

### Time Verification Failing

If time verification consistently fails:

```bash
# Test Google connectivity
curl -I https://www.google.com

# Check if firewall is blocking
sudo iptables -L OUTPUT -v -n
```

GitKeeper will still commit with a warning tag if time verification fails.

### Multiple Repositories

To run GitKeeper on multiple repositories:

1. Navigate to each repository
2. Copy `install.sh` and `gitkeeper.sh`
3. Run `./install.sh` in each repository
4. Each will get its own service (e.g., `gitkeeper-repo1`, `gitkeeper-repo2`)

View all GitKeeper services:
```bash
systemctl --user list-units "gitkeeper-*"
```

## Uninstallation

To completely remove GitKeeper from a repository:

```bash
# 1. Stop and disable the service
systemctl --user stop gitkeeper-{reponame}.service
systemctl --user disable gitkeeper-{reponame}.service

# 2. Remove service file
rm ~/.config/systemd/user/gitkeeper-{reponame}.service

# 3. Reload systemd
systemctl --user daemon-reload

# 4. Remove GitKeeper files from repository
rm gitkeeper.sh install.sh .gitkeeper.log .gitkeeper.state .discord-webhook

# 5. Remove from .gitignore (optional)
# Edit .gitignore and remove GitKeeper entries
```

## Security Considerations

**Important Security Notes:**

1. **Discord Webhook is Sensitive**
   - Anyone with your webhook URL can post to your Discord channel
   - **NEVER commit `.discord-webhook` to git**
   - It's already in `.gitignore` by default

2. **SSH Key Permissions**
   - Ensure SSH keys have correct permissions:
     ```bash
     chmod 600 ~/.ssh/id_ed25519
     chmod 644 ~/.ssh/id_ed25519.pub
     ```

3. **Service Runs as Your User**
   - GitKeeper runs with your user permissions (not root)
   - Can only access files you can access
   - Uses `PrivateTmp` and `NoNewPrivileges` for added security

4. **Logs May Contain Sensitive Information**
   - `.gitkeeper.log` contains file paths and commit messages
   - Review logs before sharing them

5. **Public Repositories**
   - Be careful with auto-committing to public repositories
   - May expose work-in-progress or sensitive data
   - Consider using private repositories for automatic backups

6. **Webhook URL Leaks**
   - If your webhook URL is leaked, regenerate it in Discord
   - Go to Discord channel settings → Integrations → Webhooks → Delete old webhook
   - Create a new webhook and update `.discord-webhook`

## How It Works

### Architecture

GitKeeper uses three components:

1. **gitkeeper.sh** - Bash script that runs as a daemon
   - Verifies system time against Google servers
   - Checks for uncommitted changes
   - Commits and pushes changes
   - Sends Discord notifications
   - Logs all operations
   - Sleeps for configured interval

2. **systemd user service** - Manages the daemon
   - Starts automatically on boot
   - Restarts on failure
   - Continues running after logout (with linger)
   - Provides logging and status monitoring

3. **.discord-webhook** - Optional configuration file
   - Contains Discord webhook URL
   - Loaded by gitkeeper.sh at runtime

### Commit Flow

```
┌─────────────────┐
│  Start Cycle    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Verify Time    │ (Check against Google)
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Check Changes  │ (git diff-index, ls-files)
└────────┬────────┘
         │
         ▼
    Has Changes?
         │
    ┌────┴────┐
    │ No      │ Yes
    ▼         ▼
  Notify   ┌─────────────┐
  & Sleep  │ git add -A  │
           └──────┬──────┘
                  │
                  ▼
           ┌─────────────┐
           │ git commit  │
           └──────┬──────┘
                  │
                  ▼
           ┌─────────────┐
           │  git push   │
           └──────┬──────┘
                  │
                  ▼
           ┌─────────────┐
           │   Notify    │ (Discord)
           └──────┬──────┘
                  │
                  ▼
           ┌─────────────┐
           │    Sleep    │ (INTERVAL_HOURS)
           └─────────────┘
```

### Why User Services?

GitKeeper uses **systemd user services** instead of system services because:

- **Update-Resistant**: Survive system updates and package upgrades
- **User-Space**: No root privileges required
- **Per-User**: Each user can have their own GitKeeper instances
- **Portable**: Service files stored in `~/.config/systemd/user/`
- **Persistent**: Continue running after logout (with linger enabled)

## Use Cases

GitKeeper is perfect for:

- **Note-taking systems**: Obsidian vaults, Notion databases, Logseq graphs
- **Configuration files**: Dotfiles, config repositories
- **Development work**: Never lose uncommitted changes
- **Documentation**: Keep wikis and docs backed up
- **Creative writing**: Novels, scripts, articles
- **Research**: Papers, data, analysis scripts
- **Learning**: Course notes, code examples, tutorials

## Contributing

Contributions are welcome! Feel free to:

- Report bugs by opening an issue
- Suggest new features
- Submit pull requests
- Share your use cases

## License

GitKeeper is released under the MIT License. See [LICENSE](LICENSE) for details.

## Support

If you encounter issues:

1. **Check the logs**: `tail -50 .gitkeeper.log`
2. **Check service status**: `systemctl --user status gitkeeper-{reponame}.service`
3. **Review troubleshooting section** above
4. **Open an issue** with logs and system information

## Credits

Created to solve the problem of losing uncommitted work and forgetting to push changes.

---

**Note**: GitKeeper is designed for personal use and small teams. For enterprise use, consider implementing additional security measures and monitoring.
