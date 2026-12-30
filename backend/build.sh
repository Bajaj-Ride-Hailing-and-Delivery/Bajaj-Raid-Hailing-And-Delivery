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

echo "Seeding required Debre Markos landmarks, road network, and tariff data..."
python manage.py seed_data

echo "Build complete!"
