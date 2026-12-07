# Z-Wave JS UI Beside Zigbee2MQTT

One Docker Compose file that runs Z-Wave JS UI, Zigbee2MQTT and Mosquitto on the same host, each radio pinned by its `/dev/serial/by-id` path.

Companion to the article: [Z-Wave JS UI Beside Your Zigbee Stick](https://sumguy.com/zwave-js-ui-home-assistant/) on SumGuy's Ramblings.

## What it does
- `zwave-js-ui`: web UI on port 8091, Z-Wave JS WebSocket server on port 3000 for Home Assistant. Data in `./zwave-js-ui/store`.
- `zigbee2mqtt`: frontend on port 8080, talks to Mosquitto, publishes Home Assistant MQTT discovery.
- `mosquitto`: minimal broker on port 1883 with anonymous access. Port 1883 is published on every host interface, so keep the host on a trusted LAN or add a password file.

## Prerequisites
- Docker with the Compose plugin. The file was validated with `docker compose config -q` on Docker 29.10.
- One Z-Wave stick and one Zigbee adapter, each plugged in (USB 2 extension cable recommended).
- Home Assistant Container, Core or OS reachable on the same network.

Image versions pinned (checked December 2026): Z-Wave JS UI 11.27.3, Zigbee2MQTT 2.14.4, Mosquitto `2` tag. The stack was not run against real radios for this README. Test with your own hardware.

## How to run
1. List your devices: `ls -l /dev/serial/by-id`.
2. Replace both `XXXX` placeholder paths in `docker-compose.yml` with your real by-id names.
3. Set `adapter:` in `zigbee2mqtt/data/configuration.yaml` to match your Zigbee adapter.
4. Copy `.env.example` to `.env` and set a real `SESSION_SECRET`.
5. Start: `docker compose up -d`.
6. Open `http://HOST:8091`. Settings > Z-Wave: set Serial port to `/dev/zwave`, generate all security keys, pick your RF region.
7. Settings > Home Assistant: enable WS Server. Turn on the "Disable Gateway" toggle if you only use Home Assistant.
8. Back up the security keys somewhere off the host.
9. In Home Assistant: Settings > Devices & services > Add integration > Z-Wave. On Home Assistant OS, clear "Use the Z-Wave JS app" first. On Container or Core, HA asks for the URL straight away. Enter `ws://HOST:3000`.
