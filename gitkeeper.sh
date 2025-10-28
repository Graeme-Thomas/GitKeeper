#!/bin/bash

# GitKeeper - Automated git repository backup with Discord notifications
# Commits changes every N hours if there are any changes
# Verifies system time against Google's servers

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

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

# Send Discord notification
send_discord_notification() {
    local title="$1"
    local description="$2"
    local color="$3"  # Decimal color: blue=7506394, green=5763719, yellow=16776960, red=15548997

    if [ -z "$DISCORD_WEBHOOK" ]; then
        log "Discord webhook not configured, skipping notification"
        return 0
    fi

    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    local json_payload=$(cat <<EOF
{
  "embeds": [{
    "title": "$title",
    "description": "$description",
    "color": $color,
    "timestamp": "$timestamp",
    "footer": {
      "text": "GitKeeper"
    }
  }]
}
EOF
)

    curl -s -H "Content-Type: application/json" \
         -d "$json_payload" \
         "$DISCORD_WEBHOOK" > /dev/null 2>&1

    if [ $? -eq 0 ]; then
        log "Discord notification sent: $title"
    else
        log "WARNING: Failed to send Discord notification"
    fi
}

# Verify time with Google
verify_time() {
    log "Verifying time with Google servers..."

    # Try to get time from Google's HTTP headers
    local google_time=$(curl -s -I https://www.google.com 2>/dev/null | grep -i "^date:" | sed 's/^date: //i')

    if [ -z "$google_time" ]; then
        log "WARNING: Could not fetch time from Google, trying alternative method..."
        google_time=$(curl -s -I https://clients1.google.com/generate_204 2>/dev/null | grep -i "^date:" | sed 's/^date: //i')
    fi

    if [ -z "$google_time" ]; then
        log "WARNING: Could not verify time with Google servers. Proceeding with system time."
        return 1
    fi

    # Convert Google time to epoch
    local google_epoch=$(date -d "$google_time" +%s 2>/dev/null)
    local system_epoch=$(date +%s)

    if [ -z "$google_epoch" ]; then
        log "WARNING: Could not parse Google time. Proceeding with system time."
        return 1
    fi

    # Calculate time difference (absolute value)
    local time_diff=$((google_epoch - system_epoch))
    local time_diff_abs=${time_diff#-}

    log "Google time: $google_time (epoch: $google_epoch)"
    log "System time: $(date) (epoch: $system_epoch)"
    log "Time difference: ${time_diff_abs} seconds"

    # If time difference is more than 5 minutes, warn but continue
    if [ $time_diff_abs -gt 300 ]; then
        log "WARNING: System time differs from Google time by more than 5 minutes!"
        log "WARNING: Consider syncing your system time. Proceeding anyway..."
        return 2
    fi

    log "Time verification successful (within 5 minutes of Google time)"
    return 0
}

# Check if there are changes to commit
has_changes() {
    cd "$REPO_DIR" || return 1

    # Check for unstaged changes, staged changes, or untracked files
    if ! git diff-index --quiet HEAD -- 2>/dev/null || \
       [ -n "$(git ls-files --others --exclude-standard 2>/dev/null)" ]; then
        return 0
    fi

    return 1
}

# Perform the commit and push
do_commit() {
    cd "$REPO_DIR" || {
        log "ERROR: Could not change to repository directory: $REPO_DIR"
        return 1
    }

    # Verify time before committing
    verify_time
    local time_status=$?

    # Check for changes
    if ! has_changes; then
        log "No changes to commit"

        # Send notification for no changes
        send_discord_notification "ℹ️ No Changes to Commit" \
            "**Status:** Repository is clean, no changes detected\n**Next check:** In $INTERVAL_HOURS hours" \
            7506394

        return 0
    fi

    log "Changes detected, preparing to commit..."

    # Add all changes
    git add -A >> "$LOG_FILE" 2>&1

    # Create commit message with timestamp
    local commit_msg="Auto-commit: $(date '+%Y-%m-%d %H:%M:%S')"
    if [ $time_status -eq 2 ]; then
        commit_msg="$commit_msg [WARNING: Time may be inaccurate]"
    fi

    # Commit
    if git commit -m "$commit_msg" >> "$LOG_FILE" 2>&1; then
        log "Commit successful: $commit_msg"

        # Try to push
        log "Attempting to push to remote..."
        if git push origin main >> "$LOG_FILE" 2>&1 || git push origin master >> "$LOG_FILE" 2>&1; then
            log "Push successful"

            # Send success notification
            local time_warning=""
            if [ $time_status -eq 2 ]; then
                time_warning="\n⚠️ Time may be inaccurate"
            fi
            send_discord_notification "✅ Commit & Push Successful" \
                "**Commit:** $commit_msg\n**Status:** Successfully pushed to remote$time_warning" \
                5763719
        else
            log "WARNING: Push failed. Changes are committed locally but not pushed to remote."
            log "Will retry on next run."

            # Send warning notification
            send_discord_notification "⚠️ Push Failed" \
                "**Commit:** $commit_msg\n**Status:** Committed locally but push to remote failed.\nWill retry on next run." \
                16776960
        fi
    else
        log "ERROR: Commit failed"

        # Send error notification
        send_discord_notification "❌ Commit Failed" \
            "**Status:** Failed to commit changes\nCheck logs for details: $LOG_FILE" \
            15548997

        return 1
    fi

    return 0
}

# Main loop
main() {
    log "=========================================="
    log "GitKeeper started"
    log "Repository: $REPO_DIR"
    log "Interval: $INTERVAL_HOURS hours"
    log "=========================================="

    # Ensure we're in a git repository
    if [ ! -d "$REPO_DIR/.git" ]; then
        log "ERROR: Not a git repository: $REPO_DIR"
        exit 1
    fi

    while true; do
        log "Starting commit cycle..."

        # Perform commit
        do_commit

        # Save timestamp of last run
        date +%s > "$STATE_FILE"

        # Wait for the interval
        log "Sleeping for $INTERVAL_HOURS hours..."
        sleep $INTERVAL_SECONDS
    done
}

# Run main function
main
