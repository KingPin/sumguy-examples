# Site: Ashcombe West (ACW)

Page id: site-acw. Owner: site operations. Last full review: 14 October 2026.

Ashcombe West is a production greenhouse in the Hills region. It has 16 irrigation zones and one plant room. The plant room holds the climate controller, the mixing tanks and the network cabinet. Growers use the wall panel for daily work. Only site operations may change the settings on this page.

## Equipment

| Item | Value |
|---|---|
| Climate controller | HC-310 |
| Installed firmware | 5.0.4 |
| Uplink | fibre |
| Irrigation zones | 16 |
| Alarm relay board | fitted, 8 channels |
| Camera recorder | nvr-acw |
| UPS | 1500 VA, tested every quarter |

The controller sits on the left rail of the plant room cabinet. The spare parts shelf holds one probe set, two valve coils and one power supply. If you take a part from the shelf, write it in the parts log on the same day.

## Telemetry

The controller publishes readings to the company broker. The connection uses TLS, and the client certificate is stored on the controller.

| Setting | Value |
|---|---|
| Broker host | broker.fernhollow.example |
| MQTT port | 8886 |
| Client id | acw-ctl-04 |
| Poll interval | 45 seconds |
| Topic root | fernhollow/acw/climate |

Each site has its own listener port, so that one noisy site cannot fill the queue of another site. Do not copy the port or the client id from another site. Two controllers with the same client id disconnect each other in a loop.

## Backup

The site database holds climate history, dosing records and the irrigation program. The backup job runs on the site server from cron.

| Setting | Value |
|---|---|
| Schedule (cron, local time) | `50 3 * * *` |
| Retention | 35 days |
| Backup host | vault-04 |
| Database port | 5436 |

The job writes a checksum file next to each dump. A dump without a checksum file is incomplete and must not be used for a restore.

## Irrigation program

| Setting | Value |
|---|---|
| Main run (cron, local time, 1 = Monday) | `20 4 * * 1,3` |
| Duration | 30 minutes |
| Valve controller port | 4722 |
| Nutrient strength target | EC 2.0 |

The main run waters all zones in sequence. Growers can start an extra run from the wall panel, but the extra run stops after ten minutes. Hand watering does not appear in the dosing record.

## Alarm relay

The relay board drives the siren and the dialler. These values are set per site.

| Setting | Value |
|---|---|
| Relay channel | 6 |
| Hold-off before alarm | 150 seconds |
| Low temperature limit | 8 C |

Test the relay on the first working day of each month. Tell the growers before the test, because the siren is loud.

## Cameras

| Setting | Value |
|---|---|
| Camera count | 9 |
| Recorder | nvr-acw |
| Footage retention | 60 days |

The cameras cover the doors, the loading area and the plant room. They do not cover the break room. Requests for footage go to the security desk.

## Access

The plant room has a key safe at the side door. The code changes every quarter and is in the password manager, not on this page. Visitors sign the paper list at the entrance. Contractors need a site escort in the plant room.

## Incident history, 2026

- **04/01:** The outdoor humidity probe reported a flat line for two days. Spiders had nested in the shield. The probe was cleaned and the shield now has a finer mesh.
- **20/02:** One circulation pump became loud at start-up. The bearing was worn. The pump was swapped with the shelf spare and a new spare was ordered.
- **02/06:** The UPS battery failed its self-test. The battery was replaced under warranty, and the old unit went to recycling.
- **01/10:** A delivery van damaged the conduit at the loading door. The cable was not cut. A steel guard was installed the next day.
- **15/11:** A firmware dialog waited for a key press after a power cut, so the panel did not come back alone. The panel setting for unattended start is now on.
