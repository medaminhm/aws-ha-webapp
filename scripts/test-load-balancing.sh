#!/usr/bin/env bash
# Sends requests to the ALB and counts which instance answered each one.
# Usage: ./scripts/test-load-balancing.sh http://<alb-dns-name> [requests]
set -euo pipefail

URL="${1:?Give the WebsiteURL output, e.g. http://my-alb-123.us-east-1.elb.amazonaws.com}"
N="${2:-20}"

for _ in $(seq 1 "$N"); do
  curl -s "$URL" | grep -o 'i-[0-9a-f]\{8,17\}' | head -1
done | sort | uniq -c
