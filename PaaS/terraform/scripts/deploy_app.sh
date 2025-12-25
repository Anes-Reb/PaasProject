#!/bin/bash

# Input: GitHub repo URL
GIT_URL=$1

# Create app directory
mkdir -p /opt
cd /opt

# Remove old app if exists
rm -rf app

# Clone the Git repository
git clone "$GIT_URL" app
cd app || { echo "[ERROR] Failed to cd into app directory"; exit 1; }

echo "[INFO] Cloned repo from $GIT_URL"

# ----- Detect framework and start app -----

# Django
if [[ -f "manage.py" ]]; then
    echo "[INFO] Django project detected."
    python3 -m pip install -r requirements.txt || echo "[WARN] Failed to install requirements"
    python3 manage.py migrate
    nohup python3 manage.py runserver 0.0.0.0:80 &

# Node.js (package.json)
elif [[ -f "package.json" ]]; then
    echo "[INFO] Node.js project detected."
    npm install || echo "[WARN] npm install failed"
    nohup npm start -- --port=80 &

# Laravel (artisan)
elif [[ -f "artisan" ]]; then
    echo "[INFO] Laravel project detected."
    composer install || echo "[WARN] composer install failed"
    php artisan migrate
    nohup php artisan serve --host=0.0.0.0 --port=80 &

else
    echo "[ERROR] Could not detect framework."
    exit 1
fi

echo "[INFO] Application started successfully."
