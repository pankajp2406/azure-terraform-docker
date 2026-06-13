#!/bin/sh
set -e

echo "[logrotate] Starting logrotate container..."

# Run an immediate rotation on startup to verify config is valid
logrotate --debug /etc/logrotate.conf
echo "[logrotate] Config OK. Scheduling cron job..."

# Schedule logrotate to run daily at 02:00 AM
echo "0 2 * * * logrotate /etc/logrotate.conf -s /var/lib/logrotate/status >> /var/log/logrotate-cron.log 2>&1" | crontab -

# Also run every 6 hours for freshness in dev
echo "0 */6 * * * logrotate /etc/logrotate.conf -s /var/lib/logrotate/status >> /var/log/logrotate-cron.log 2>&1" | crontab -

echo "[logrotate] Cron job installed. Starting cron daemon..."

# Keep container alive via cron daemon (foreground mode)
crond -f -l 8
