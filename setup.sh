#!/bin/bash
set -e

# Check for required arguments
if [ $# -lt 2 ]; then
    echo "Usage: $0 <user_email> <storage_volume_dir>"
    echo "Example: $0 user@example.com my-storage"
    exit 1
fi

USER_EMAIL="$1"
STORAGE_VOLUME_DIR="$2"
STORAGE_PATH="$HOME/$STORAGE_VOLUME_DIR"
UV_ENV_FILE="$STORAGE_PATH/uv-env"

echo "Setting up Lambda Cloud VM..."
echo "Email: $USER_EMAIL"
echo "Storage volume: $STORAGE_PATH"
echo ""

# Step 1: Generate SSH key
echo "=== Generating SSH key ==="
if [ ! -f ~/.ssh/id_ed25519 ]; then
    ssh-keygen -t ed25519 -C "$USER_EMAIL" -f ~/.ssh/id_ed25519 -N ""
    echo "Public key (for github etc):"
    cat ~/.ssh/id_ed25519.pub
    echo ""
else
    echo "SSH key already exists at ~/.ssh/id_ed25519"
    echo "Public key:"
    cat ~/.ssh/id_ed25519.pub
    echo ""
fi

# Start ssh-agent and add key
eval $(ssh-agent -s) > /dev/null 2>&1
ssh-add ~/.ssh/id_ed25519 2>/dev/null || true
echo ""

# Step 2: Install uv
echo "=== Installing uv ==="
if command -v uv &> /dev/null; then
    echo "uv is already installed"
    uv --version
else
    curl -LsSf https://astral.sh/uv/install.sh | sh
fi
echo ""

# Step 3: Create storage directory structure
echo "=== Setting up storage directories ==="
mkdir -p "$STORAGE_PATH/uv_dirs/python"
mkdir -p "$STORAGE_PATH/uv_dirs/.cache"
mkdir -p "$STORAGE_PATH/uv_dirs/tools"
echo "Created directories in $STORAGE_PATH/uv_dirs/"
echo ""

# Step 4: Create UV environment file
echo "=== Creating UV environment file ==="
cat > "$UV_ENV_FILE" << EOF
export UV_PYTHON_INSTALL_DIR="$STORAGE_PATH/uv_dirs/python"
export UV_CACHE_DIR="$STORAGE_PATH/uv_dirs/.cache"
export UV_TOOL_DIR="$STORAGE_PATH/uv_dirs/tools"
EOF

echo "UV environment file created at: $UV_ENV_FILE"
echo ""

# Step 5: Add UV paths to shell configuration files
echo "=== Adding UV paths to shell configuration ==="

# Function to add UV configuration to a shell rc file
add_uv_to_shellrc() {
    local rc_file="$1"
    local uv_path_comment="# UV configuration (added by lambda-instance-setup)"
    local uv_bin_path="# Add UV binary to PATH if not already present"
    local uv_env_source="# Source UV environment variables"

    if [ -f "$rc_file" ]; then
        # Check if UV configuration already exists
        if ! grep -q "UV configuration (added by lambda-instance-setup)" "$rc_file" 2>/dev/null; then
            echo "" >> "$rc_file"
            echo "$uv_path_comment" >> "$rc_file"
            echo "$uv_bin_path" >> "$rc_file"
            echo 'export PATH="$HOME/.cargo/bin:$HOME/.local/bin:$PATH"' >> "$rc_file"
            echo "$uv_env_source" >> "$rc_file"
            echo "[ -f \"$UV_ENV_FILE\" ] && source \"$UV_ENV_FILE\"" >> "$rc_file"
            echo "Added UV configuration to $rc_file"
        else
            echo "UV configuration already exists in $rc_file"
        fi
    else
        echo "Creating $rc_file with UV configuration"
        cat > "$rc_file" << EOF
$uv_path_comment
$uv_bin_path
export PATH="\$HOME/.cargo/bin:\$HOME/.local/bin:\$PATH"
$uv_env_source
[ -f "$UV_ENV_FILE" ] && source "$UV_ENV_FILE"
EOF
    fi
}

# Add to both .bashrc and .zshrc
add_uv_to_shellrc "$HOME/.bashrc"
add_uv_to_shellrc "$HOME/.zshrc"

echo ""
echo "UV paths have been added to shell configuration files."
echo "Start a new shell session or run: source ~/.bashrc (or source ~/.zshrc)"
