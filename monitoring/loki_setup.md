# Loki Monitoring Setup

## Overview

The monitoring stack uses Grafana Loki, Promtail, and Grafana to collect,
store, and explore NGINX access logs from the Nomad-managed application.

- **Loki 3.5.1:** Log aggregation and querying.
- **Promtail 3.5.1:** Discovers Docker containers and ships their logs to Loki.
- **Grafana 12.1.1:** Log exploration and visualisation.

All services run locally using Docker Compose.

## Architecture

1. The NGINX application runs as a Docker task managed by Nomad.
2. NGINX writes access logs to standard output.
3. Docker stores the container output using its `json-file` logging driver.
4. Promtail discovers Docker containers through the Docker socket.
5. Promtail filters for containers carrying the Nomad allocation ID label.
6. Promtail reads the container log files and forwards entries to Loki.
7. Grafana queries Loki through its provisioned data source.

## Start the monitoring stack

From the repository root:

```bash
docker compose -f monitoring/docker-compose.yaml pull
docker compose -f monitoring/docker-compose.yaml up -d
docker compose -f monitoring/docker-compose.yaml ps
