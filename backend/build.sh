#!/usr/bin/env bash
# Render.com build script for Smart Bajaj Backend

set -o errexit  # Exit on error

echo "Installing Python dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

echo "Collecting static files..."
python manage.py collectstatic --no-input

echo "Running database migrations..."
python manage.py migrate --no-input

echo "Creating admin superuser..."
python manage.py create_admin

echo "Build complete!"
