#!/bin/bash

# GitKeeper Installation Script
# Installs and configures GitKeeper auto-commit service with Discord notifications

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Configuration
INTERVAL_HOURS=${INTERVAL_HOURS:-8}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}     GitKeeper Installation${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""
}

check_requirements() {
    print_info "Checking requirements..."

    # Check if running on Linux
    if [[ "$(uname)" != "Linux" ]]; then
        print_error "This script only works on Linux systems with systemd"
        exit 1
    fi

    # Check if in a git repository
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        print_error "Not in a git repository. Please run this from your repository root."
        exit 1
    fi

    # Check for required commands
    local missing_commands=()
    for cmd in git curl systemctl; do
        if ! command -v "$cmd" &> /dev/null; then
            missing_commands+=("$cmd")
        fi
    done

    if [ ${#missing_commands[@]} -gt 0 ]; then
        print_error "Missing required commands: ${missing_commands[*]}"
        print_info "Please install them using your package manager"
        exit 1
    fi

    # Check for systemd user directory
    if ! systemctl --user status &> /dev/null; then
        print_error "systemd user services are not available"
        exit 1
    fi

    print_success "All requirements met"
}

prompt_discord_webhook() {
    print_info "Discord webhook configuration"
    echo ""
    echo "To receive Discord notifications, you need a webhook URL."
    echo "You can create one in Discord: Server Settings → Integrations → Webhooks"
    echo ""
    echo "Enter your Discord webhook URL (or press Enter to skip):"
    read -r webhook_url

    if [ -z "$webhook_url" ]; then
        print_warning "Skipping Discord webhook setup. You can add it later."
        return 0
    fi

    # Validate webhook URL format
    if [[ ! "$webhook_url" =~ ^https://discord\.com/api/webhooks/ ]] && \
       [[ ! "$webhook_url" =~ ^https://discordapp\.com/api/webhooks/ ]]; then
        print_warning "Invalid webhook URL format. Expected https://discord.com/api/webhooks/..."
        print_warning "Skipping webhook setup. You can add it manually to .discord-webhook"
        return 0
    fi

    # Save webhook to file
    echo "$webhook_url" > .discord-webhook
    print_success "Discord webhook saved to .discord-webhook"

    # Add to .gitignore if not already there
    if [ -f .gitignore ]; then
        if ! grep -q "^.discord-webhook$" .gitignore; then
            echo ".discord-webhook" >> .gitignore
            print_info "Added .discord-webhook to .gitignore"
        fi
    else
        echo ".discord-webhook" > .gitignore
        print_info "Created .gitignore with .discord-webhook"
    fi
}

setup_gitkeeper_script() {
    print_info "Setting up GitKeeper script..."

    local script_path="./gitkeeper.sh"

    # Check if gitkeeper.sh exists
    if [ ! -f "$script_path" ]; then
        print_error "gitkeeper.sh not found in current directory"
        print_info "Please ensure gitkeeper.sh is in the same directory as install.sh"
        exit 1
    fi

    # Make executable
    chmod +x "$script_path"
    print_success "GitKeeper script is ready"
}

create_systemd_service() {
    print_info "Creating systemd service..."

    # Get repository name for service naming
    local repo_name=$(basename "$(git rev-parse --show-toplevel)")
    local service_name="gitkeeper-${repo_name}"
    local repo_path="$(git rev-parse --show-toplevel)"

    print_info "Service name: ${service_name}.service"
    print_info "Repository: $repo_path"

    local service_dir="$HOME/.config/systemd/user"
    mkdir -p "$service_dir"

    local service_path="$service_dir/${service_name}.service"

    # Check if service already exists
    if [ -f "$service_path" ]; then
        print_warning "Service ${service_name}.service already exists"
        read -p "Do you want to reinstall? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "Installation cancelled"
            exit 0
        fi
        print_info "Stopping existing service..."
        systemctl --user stop "${service_name}.service" 2>/dev/null || true
    fi

    # Detect SSH key
    local ssh_key=""
    if [ -f "$HOME/.ssh/id_ed25519" ]; then
        ssh_key="$HOME/.ssh/id_ed25519"
        print_info "Using SSH key: id_ed25519"
    elif [ -f "$HOME/.ssh/id_rsa" ]; then
        ssh_key="$HOME/.ssh/id_rsa"
        print_info "Using SSH key: id_rsa"
    else
        print_warning "No SSH key found (checked id_ed25519 and id_rsa)"
        print_warning "If using SSH for git, you may need to configure authentication"
    fi

    # Create service file
    cat > "$service_path" << EOFSERVICE
[Unit]
Description=GitKeeper Auto-Commit Service for ${repo_name}
Documentation=https://github.com/yourusername/GitKeeper
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=${repo_path}/gitkeeper.sh
Restart=always
RestartSec=60
StandardOutput=journal
StandardError=journal

# Security settings
PrivateTmp=yes
NoNewPrivileges=yes

# Environment
Environment="PATH=/usr/local/bin:/usr/bin:/bin"
Environment="HOME=${HOME}"
Environment="INTERVAL_HOURS=${INTERVAL_HOURS}"
EOFSERVICE

    # Add SSH config if key exists
    if [ -n "$ssh_key" ]; then
        echo "Environment=\"GIT_SSH_COMMAND=ssh -i ${ssh_key} -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -F /dev/null\"" >> "$service_path"
    fi

    cat >> "$service_path" << EOFSERVICE
WorkingDirectory=${repo_path}

[Install]
WantedBy=default.target
EOFSERVICE

    print_success "Systemd service created"

    # Store service name for later use
    SERVICE_NAME="$service_name"
}

enable_and_start_service() {
    print_info "Enabling and starting service..."

    # Reload systemd
    systemctl --user daemon-reload

    # Enable service (start on boot)
    systemctl --user enable "${SERVICE_NAME}.service"

    # Enable linger (keeps service running after logout)
    if loginctl enable-linger "$USER" 2>/dev/null; then
        print_success "Enabled user linger (service will run after logout)"
    else
        print_warning "Could not enable linger (service may stop after logout)"
        print_info "You may need to run: loginctl enable-linger $USER"
    fi

    # Start the service
    systemctl --user start "${SERVICE_NAME}.service"

    # Wait a moment for service to start
    sleep 2

    # Check status
    if systemctl --user is-active --quiet "${SERVICE_NAME}.service"; then
        print_success "Service is running!"
    else
        print_error "Service failed to start"
        print_info "Check status with: systemctl --user status ${SERVICE_NAME}.service"
        exit 1
    fi
}

print_completion_info() {
    local repo_path="$(git rev-parse --show-toplevel)"

    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}     Installation Complete!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "GitKeeper is now running and will automatically commit changes"
    echo "every ${INTERVAL_HOURS} hours."
    echo ""
    echo -e "${BLUE}Useful Commands:${NC}"
    echo "  Check status:  systemctl --user status ${SERVICE_NAME}.service"
    echo "  View logs:     tail -f ${repo_path}/.gitkeeper.log"
    echo "  Stop service:  systemctl --user stop ${SERVICE_NAME}.service"
    echo "  Start service: systemctl --user start ${SERVICE_NAME}.service"
    echo "  Restart:       systemctl --user restart ${SERVICE_NAME}.service"
    echo ""
    echo -e "${BLUE}Configuration:${NC}"
    echo "  Edit gitkeeper.sh to change the commit interval (INTERVAL_HOURS)"
    echo "  Add Discord webhook to .discord-webhook file if you skipped it"
    echo ""
    echo -e "${YELLOW}Important:${NC}"
    echo "  Make sure .discord-webhook is in your .gitignore!"
    echo "  Never commit your Discord webhook URL to git."
    echo ""
    echo "For more information, see README.md"
    echo ""
}

# Main installation flow
main() {
    print_header

    check_requirements
    prompt_discord_webhook
    setup_gitkeeper_script
    create_systemd_service
    enable_and_start_service
    print_completion_info
}

# Run installer
main
