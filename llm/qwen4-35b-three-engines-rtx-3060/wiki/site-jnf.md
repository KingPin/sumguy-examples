# Site: Juniper Flats (JNF)

Page id: site-jnf. Owner: site operations. Last full review: 14 October 2026.

Juniper Flats is a production greenhouse in the Plains region. It has 11 irrigation zones and one plant room. The plant room holds the climate controller, the mixing tanks and the network cabinet. Growers use the wall panel for daily work. Only site operations may change the settings on this page.

## Equipment

| Item | Value |
|---|---|
| Climate controller | HC-400 |
| Installed firmware | 6.1.0 |
| Uplink | LTE |
| Irrigation zones | 11 |
| Alarm relay board | fitted, 8 channels |
| Camera recorder | nvr-jnf |
| UPS | 1500 VA, tested every quarter |

The controller sits on the left rail of the plant room cabinet. The spare parts shelf holds one probe set, two valve coils and one power supply. If you take a part from the shelf, write it in the parts log on the same day.

## Telemetry

The controller publishes readings to the company broker. The connection uses TLS, and the client certificate is stored on the controller.

| Setting | Value |
|---|---|
| Broker host | broker.fernhollow.example |
| MQTT port | 8895 |
| Client id | jnf-ctl-02 |
| Poll interval | 40 seconds |
| Topic root | fernhollow/jnf/climate |

Each site has its own listener port, so that one noisy site cannot fill the queue of another site. Do not copy the port or the client id from another site. Two controllers with the same client id disconnect each other in a loop.

## Backup

The site database holds climate history, dosing records and the irrigation program. The backup job runs on the site server from cron.

| Setting | Value |
|---|---|
| Schedule (cron, local time) | `0 4 * * *` |
| Retention | 25 days |
| Backup host | vault-04 |
| Database port | 5444 |

The job writes a checksum file next to each dump. A dump without a checksum file is incomplete and must not be used for a restore.

## Irrigation program

| Setting | Value |
|---|---|
| Main run (cron, local time, 1 = Monday) | `0 5 * * 3,7` |
| Duration | 38 minutes |
| Valve controller port | 4751 |
| Nutrient strength target | EC 2.0 |

The main run waters all zones in sequence. Growers can start an extra run from the wall panel, but the extra run stops after ten minutes. Hand watering does not appear in the dosing record.

## Alarm relay

The relay board drives the siren and the dialler. These values are set per site.

| Setting | Value |
|---|---|
| Relay channel | 5 |
| Hold-off before alarm | 130 seconds |
| Low temperature limit | 3 C |

Test the relay on the first working day of each month. Tell the growers before the test, because the siren is loud.

## Cameras

| Setting | Value |
|---|---|
| Camera count | 6 |
| Recorder | nvr-jnf |
| Footage retention | 28 days |

The cameras cover the doors, the loading area and the plant room. They do not cover the break room. Requests for footage go to the security desk.

## Access

The plant room has a key safe at the side door. The code changes every quarter and is in the password manager, not on this page. Visitors sign the paper list at the entrance. Contractors need a site escort in the plant room.

## Incident history, 2026

- **18/04:** Condensation in the junction box behind bay 2 tripped the residual current breaker. The electrician resealed the gland and added a drain hole. No data was lost.
- **09/05:** One circulation pump became loud at start-up. The bearing was worn. The pump was swapped with the shelf spare and a new spare was ordered.
- **05/09:** A firmware dialog waited for a key press after a power cut, so the panel did not come back alone. The panel setting for unattended start is now on.
- **22/10:** The clock on the wall panel drifted by several minutes, because the time server name was mistyped. The name was corrected and checked on all panels.
- **03/11:** The leak sensor under the mixing bench alarmed three nights in a row. The cause was a hose used for floor cleaning, not a leak.
