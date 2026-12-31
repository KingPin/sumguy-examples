# Site: Greywater (GRW)

Page id: site-grw. Owner: site operations. Last full review: 14 October 2026.

Greywater is a production greenhouse in the Coast region. It has 24 irrigation zones and one plant room. The plant room holds the climate controller, the mixing tanks and the network cabinet. Growers use the wall panel for daily work. Only site operations may change the settings on this page.

## Equipment

| Item | Value |
|---|---|
| Climate controller | HC-400 |
| Installed firmware | 6.1.0 |
| Uplink | fibre |
| Irrigation zones | 24 |
| Alarm relay board | fitted, 8 channels |
| Camera recorder | nvr-grw |
| UPS | 1500 VA, tested every quarter |

The controller sits on the left rail of the plant room cabinet. The spare parts shelf holds one probe set, two valve coils and one power supply. If you take a part from the shelf, write it in the parts log on the same day.

## Telemetry

The controller publishes readings to the company broker. The connection uses TLS, and the client certificate is stored on the controller.

| Setting | Value |
|---|---|
| Broker host | broker.fernhollow.example |
| MQTT port | 8894 |
| Client id | grw-ctl-01 |
| Poll interval | 15 seconds |
| Topic root | fernhollow/grw/climate |

Each site has its own listener port, so that one noisy site cannot fill the queue of another site. Do not copy the port or the client id from another site. Two controllers with the same client id disconnect each other in a loop.

## Backup

The site database holds climate history, dosing records and the irrigation program. The backup job runs on the site server from cron.

| Setting | Value |
|---|---|
| Schedule (cron, local time) | `30 0 * * *` |
| Retention | 35 days |
| Backup host | vault-01 |
| Database port | 5443 |

The job writes a checksum file next to each dump. A dump without a checksum file is incomplete and must not be used for a restore.

## Irrigation program

| Setting | Value |
|---|---|
| Main run (cron, local time, 1 = Monday) | `55 4 * * 1,6` |
| Duration | 48 minutes |
| Valve controller port | 4749 |
| Nutrient strength target | EC 2.5 |

The main run waters all zones in sequence. Growers can start an extra run from the wall panel, but the extra run stops after ten minutes. Hand watering does not appear in the dosing record.

## Alarm relay

The relay board drives the siren and the dialler. These values are set per site.

| Setting | Value |
|---|---|
| Relay channel | 8 |
| Hold-off before alarm | 55 seconds |
| Low temperature limit | 8 C |

Test the relay on the first working day of each month. Tell the growers before the test, because the siren is loud.

## Cameras

| Setting | Value |
|---|---|
| Camera count | 14 |
| Recorder | nvr-grw |
| Footage retention | 60 days |

The cameras cover the doors, the loading area and the plant room. They do not cover the break room. Requests for footage go to the security desk.

## Access

The plant room has a key safe at the side door. The code changes every quarter and is in the password manager, not on this page. Visitors sign the paper list at the entrance. Contractors need a site escort in the plant room.

## Incident history, 2026

- **17/02:** The greenhouse shade motor ran against its end stop. The limit switch had slipped. It was fixed with thread lock and is now part of the monthly check.
- **07/03:** Algae blocked the inlet filter and the flow reading dropped slowly over a week. The filter is now rinsed on the first Monday of each month.
- **05/04:** A grower reported wrong units on a printed report. The report template used the old unit label. The stored values were correct.
- **13/08:** A firmware dialog waited for a key press after a power cut, so the panel did not come back alone. The panel setting for unattended start is now on.
- **23/09:** A delivery van damaged the conduit at the loading door. The cable was not cut. A steel guard was installed the next day.
