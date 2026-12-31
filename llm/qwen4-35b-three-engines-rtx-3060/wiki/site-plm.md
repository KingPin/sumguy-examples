# Site: Pellham (PLM)

Page id: site-plm. Owner: site operations. Last full review: 14 October 2026.

Pellham is a production greenhouse in the Valley region. It has 13 irrigation zones and one plant room. The plant room holds the climate controller, the mixing tanks and the network cabinet. Growers use the wall panel for daily work. Only site operations may change the settings on this page.

## Equipment

| Item | Value |
|---|---|
| Climate controller | HC-310 |
| Installed firmware | 5.0.4 |
| Uplink | fibre |
| Irrigation zones | 13 |
| Alarm relay board | fitted, 8 channels |
| Camera recorder | nvr-plm |
| UPS | 1500 VA, tested every quarter |

The controller sits on the left rail of the plant room cabinet. The spare parts shelf holds one probe set, two valve coils and one power supply. If you take a part from the shelf, write it in the parts log on the same day.

## Telemetry

The controller publishes readings to the company broker. The connection uses TLS, and the client certificate is stored on the controller.

| Setting | Value |
|---|---|
| Broker host | broker.fernhollow.example |
| MQTT port | 8892 |
| Client id | plm-ctl-02 |
| Poll interval | 30 seconds |
| Topic root | fernhollow/plm/climate |

Each site has its own listener port, so that one noisy site cannot fill the queue of another site. Do not copy the port or the client id from another site. Two controllers with the same client id disconnect each other in a loop.

## Backup

The site database holds climate history, dosing records and the irrigation program. The backup job runs on the site server from cron.

| Setting | Value |
|---|---|
| Schedule (cron, local time) | `15 2 * * *` |
| Retention | 30 days |
| Backup host | vault-03 |
| Database port | 5442 |

The job writes a checksum file next to each dump. A dump without a checksum file is incomplete and must not be used for a restore.

## Irrigation program

| Setting | Value |
|---|---|
| Main run (cron, local time, 1 = Monday) | `35 4 * * 2,4` |
| Duration | 28 minutes |
| Valve controller port | 4747 |
| Nutrient strength target | EC 2.1 |

The main run waters all zones in sequence. Growers can start an extra run from the wall panel, but the extra run stops after ten minutes. Hand watering does not appear in the dosing record.

## Alarm relay

The relay board drives the siren and the dialler. These values are set per site.

| Setting | Value |
|---|---|
| Relay channel | 3 |
| Hold-off before alarm | 110 seconds |
| Low temperature limit | 7 C |

Test the relay on the first working day of each month. Tell the growers before the test, because the siren is loud.

## Cameras

| Setting | Value |
|---|---|
| Camera count | 7 |
| Recorder | nvr-plm |
| Footage retention | 30 days |

The cameras cover the doors, the loading area and the plant room. They do not cover the break room. Requests for footage go to the security desk.

## Access

The plant room has a key safe at the side door. The code changes every quarter and is in the password manager, not on this page. Visitors sign the paper list at the entrance. Contractors need a site escort in the plant room.

## Incident history, 2026

- **10/02:** The vent actuator in the propagation bay stuck half open during a storm. The gear was greased, and the storm checklist now names this actuator.
- **27/06:** Algae blocked the inlet filter and the flow reading dropped slowly over a week. The filter is now rinsed on the first Monday of each month.
- **09/08:** A firmware dialog waited for a key press after a power cut, so the panel did not come back alone. The panel setting for unattended start is now on.
- **18/09:** The outdoor humidity probe reported a flat line for two days. Spiders had nested in the shield. The probe was cleaned and the shield now has a finer mesh.
- **16/11:** A contractor unplugged the network cabinet to use the socket for a pressure washer. The socket now has a locked cover and a printed label.
