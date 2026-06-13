FROM alpine:3.19

RUN apk add --no-cache logrotate dcron

# Copy logrotate app configs
COPY logrotate.d/ /etc/logrotate.d/

# Copy and wire up entrypoint
COPY scripts/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# State file directory
RUN mkdir -p /var/lib/logrotate

ENTRYPOINT ["/entrypoint.sh"]
