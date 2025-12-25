#!/bin/bash

FRAMEWORK=$1

apt update -y
apt install -y git curl unzip

# --------------------
# Install Django
# --------------------
if [[ "$FRAMEWORK" == "django" ]]; then
    echo "[INFO] Installing Django environment..."
    apt install -y python3 python3-pip
    pip3 install django

# --------------------
# Install Laravel
# --------------------
elif [[ "$FRAMEWORK" == "laravel" ]]; then
    echo "[INFO] Installing Laravel environment..."
    apt install -y php php-mbstring php-xml php-zip php-curl php-mysql composer

# --------------------
# Install Node.js
# --------------------
elif [[ "$FRAMEWORK" == "node" ]]; then
    echo "[INFO] Installing Node.js environment..."
    apt install -y nodejs npm

else
    echo "[ERROR] Unknown framework: $FRAMEWORK"
    exit 1
fi

echo "[INFO] Framework installation completed."
