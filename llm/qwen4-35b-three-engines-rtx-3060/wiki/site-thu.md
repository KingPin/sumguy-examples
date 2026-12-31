# Site: Thornley Upper (THU)

Page id: site-thu. Owner: site operations. Last full review: 14 October 2026.

Thornley Upper is a production greenhouse in the Hills region. It has 9 irrigation zones and one plant room. The plant room holds the climate controller, the mixing tanks and the network cabinet. Growers use the wall panel for daily work. Only site operations may change the settings on this page.

## Equipment

| Item | Value |
|---|---|
| Climate controller | HC-220 |
| Installed firmware | 4.2.3 |
| Uplink | LTE |
| Irrigation zones | 9 |
| Alarm relay board | fitted, 8 channels |
| Camera recorder | nvr-thu |
| UPS | 1500 VA, tested every quarter |

The controller sits on the left rail of the plant room cabinet. The spare parts shelf holds one probe set, two valve coils and one power supply. If you take a part from the shelf, write it in the parts log on the same day.

## Telemetry

The controller publishes readings to the company broker. The connection uses TLS, and the client certificate is stored on the controller.

| Setting | Value |
|---|---|
| Broker host | broker.fernhollow.example |
| MQTT port | 8887 |
| Client id | thu-ctl-01 |
| Poll interval | 30 seconds |
| Topic root | fernhollow/thu/climate |

Each site has its own listener port, so that one noisy site cannot fill the queue of another site. Do not copy the port or the client id from another site. Two controllers with the same client id disconnect each other in a loop.

## Backup

The site database holds climate history, dosing records and the irrigation program. The backup job runs on the site server from cron.

| Setting | Value |
|---|---|
| Schedule (cron, local time) | `5 1 * * *` |
| Retention | 21 days |
| Backup host | vault-02 |
| Database port | 5437 |

The job writes a checksum file next to each dump. A dump without a checksum file is incomplete and must not be used for a restore.

## Irrigation program

| Setting | Value |
|---|---|
| Main run (cron, local time, 1 = Monday) | `10 6 * * 3,6` |
| Duration | 20 minutes |
| Valve controller port | 4730 |
| Nutrient strength target | EC 1.8 |

The main run waters all zones in sequence. Growers can start an extra run from the wall panel, but the extra run stops after ten minutes. Hand watering does not appear in the dosing record.

## Alarm relay

The relay board drives the siren and the dialler. These values are set per site.

| Setting | Value |
|---|---|
| Relay channel | 4 |
| Hold-off before alarm | 75 seconds |
| Low temperature limit | 4 C |

Test the relay on the first working day of each month. Tell the growers before the test, because the siren is loud.

## Cameras

| Setting | Value |
|---|---|
| Camera count | 5 |
| Recorder | nvr-thu |
| Footage retention | 30 days |

The cameras cover the doors, the loading area and the plant room. They do not cover the break room. Requests for footage go to the security desk.

## Access

The plant room has a key safe at the side door. The code changes every quarter and is in the password manager, not on this page. Visitors sign the paper list at the entrance. Contractors need a site escort in the plant room.

## Incident history, 2026

- **01/01:** Growers saw stale readings on the wall display. The display had lost Wi-Fi after a channel change. The controller itself was fine and kept its schedule.
- **19/02:** The clock on the wall panel drifted by several minutes, because the time server name was mistyped. The name was corrected and checked on all panels.
- **05/04:** Algae blocked the inlet filter and the flow reading dropped slowly over a week. The filter is now rinsed on the first Monday of each month.
- **07/07:** The greenhouse shade motor ran against its end stop. The limit switch had slipped. It was fixed with thread lock and is now part of the monthly check.
- **14/10:** One circulation pump became loud at start-up. The bearing was worn. The pump was swapped with the shelf spare and a new spare was ordered.
