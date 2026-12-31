# Site: Fenwick (FNW)

Page id: site-fnw. Owner: site operations. Last full review: 14 October 2026.

Fenwick is a production greenhouse in the Coast region. It has 7 irrigation zones and one plant room. The plant room holds the climate controller, the mixing tanks and the network cabinet. Growers use the wall panel for daily work. Only site operations may change the settings on this page.

## Equipment

| Item | Value |
|---|---|
| Climate controller | HC-220 |
| Installed firmware | 4.1.7 |
| Uplink | LTE |
| Irrigation zones | 7 |
| Alarm relay board | fitted, 8 channels |
| Camera recorder | nvr-fnw |
| UPS | 1500 VA, tested every quarter |

The controller sits on the left rail of the plant room cabinet. The spare parts shelf holds one probe set, two valve coils and one power supply. If you take a part from the shelf, write it in the parts log on the same day.

## Telemetry

The controller publishes readings to the company broker. The connection uses TLS, and the client certificate is stored on the controller.

| Setting | Value |
|---|---|
| Broker host | broker.fernhollow.example |
| MQTT port | 8891 |
| Client id | fnw-ctl-01 |
| Poll interval | 60 seconds |
| Topic root | fernhollow/fnw/climate |

Each site has its own listener port, so that one noisy site cannot fill the queue of another site. Do not copy the port or the client id from another site. Two controllers with the same client id disconnect each other in a loop.

## Backup

The site database holds climate history, dosing records and the irrigation program. The backup job runs on the site server from cron.

| Setting | Value |
|---|---|
| Schedule (cron, local time) | `45 3 * * *` |
| Retention | 14 days |
| Backup host | vault-02 |
| Database port | 5441 |

The job writes a checksum file next to each dump. A dump without a checksum file is incomplete and must not be used for a restore.

## Irrigation program

| Setting | Value |
|---|---|
| Main run (cron, local time, 1 = Monday) | `25 6 * * 1,5` |
| Duration | 18 minutes |
| Valve controller port | 4745 |
| Nutrient strength target | EC 1.6 |

The main run waters all zones in sequence. Growers can start an extra run from the wall panel, but the extra run stops after ten minutes. Hand watering does not appear in the dosing record.

## Alarm relay

The relay board drives the siren and the dialler. These values are set per site.

| Setting | Value |
|---|---|
| Relay channel | 2 |
| Hold-off before alarm | 80 seconds |
| Low temperature limit | 5 C |

Test the relay on the first working day of each month. Tell the growers before the test, because the siren is loud.

## Cameras

| Setting | Value |
|---|---|
| Camera count | 3 |
| Recorder | nvr-fnw |
| Footage retention | 14 days |

The cameras cover the doors, the loading area and the plant room. They do not cover the break room. Requests for footage go to the security desk.

## Access

The plant room has a key safe at the side door. The code changes every quarter and is in the password manager, not on this page. Visitors sign the paper list at the entrance. Contractors need a site escort in the plant room.

## Incident history, 2026

- **11/01:** One circulation pump became loud at start-up. The bearing was worn. The pump was swapped with the shelf spare and a new spare was ordered.
- **13/04:** Growers saw stale readings on the wall display. The display had lost Wi-Fi after a channel change. The controller itself was fine and kept its schedule.
- **01/05:** A grower reported wrong units on a printed report. The report template used the old unit label. The stored values were correct.
- **09/10:** The UPS battery failed its self-test. The battery was replaced under warranty, and the old unit went to recycling.
- **04/11:** The greenhouse shade motor ran against its end stop. The limit switch had slipped. It was fixed with thread lock and is now part of the monthly check.
