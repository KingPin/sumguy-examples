# Site: Thornley Lower (THL)

Page id: site-thl. Owner: site operations. Last full review: 14 October 2026.

Thornley Lower is a production greenhouse in the Hills region. It has 8 irrigation zones and one plant room. The plant room holds the climate controller, the mixing tanks and the network cabinet. Growers use the wall panel for daily work. Only site operations may change the settings on this page.

## Equipment

| Item | Value |
|---|---|
| Climate controller | HC-220 |
| Installed firmware | 4.2.3 |
| Uplink | LTE |
| Irrigation zones | 8 |
| Alarm relay board | fitted, 8 channels |
| Camera recorder | nvr-thl |
| UPS | 1500 VA, tested every quarter |

The controller sits on the left rail of the plant room cabinet. The spare parts shelf holds one probe set, two valve coils and one power supply. If you take a part from the shelf, write it in the parts log on the same day.

## Telemetry

The controller publishes readings to the company broker. The connection uses TLS, and the client certificate is stored on the controller.

| Setting | Value |
|---|---|
| Broker host | broker.fernhollow.example |
| MQTT port | 8888 |
| Client id | thl-ctl-01 |
| Poll interval | 35 seconds |
| Topic root | fernhollow/thl/climate |

Each site has its own listener port, so that one noisy site cannot fill the queue of another site. Do not copy the port or the client id from another site. Two controllers with the same client id disconnect each other in a loop.

## Backup

The site database holds climate history, dosing records and the irrigation program. The backup job runs on the site server from cron.

| Setting | Value |
|---|---|
| Schedule (cron, local time) | `35 2 * * *` |
| Retention | 21 days |
| Backup host | vault-03 |
| Database port | 5438 |

The job writes a checksum file next to each dump. A dump without a checksum file is incomplete and must not be used for a restore.

## Irrigation program

| Setting | Value |
|---|---|
| Main run (cron, local time, 1 = Monday) | `40 6 * * 3,6` |
| Duration | 22 minutes |
| Valve controller port | 4732 |
| Nutrient strength target | EC 1.7 |

The main run waters all zones in sequence. Growers can start an extra run from the wall panel, but the extra run stops after ten minutes. Hand watering does not appear in the dosing record.

## Cameras

| Setting | Value |
|---|---|
| Camera count | 4 |
| Recorder | nvr-thl |
| Footage retention | 14 days |

The cameras cover the doors, the loading area and the plant room. They do not cover the break room. Requests for footage go to the security desk.

## Access

The plant room has a key safe at the side door. The code changes every quarter and is in the password manager, not on this page. Visitors sign the paper list at the entrance. Contractors need a site escort in the plant room.

## Incident history, 2026

- **15/04:** Growers saw stale readings on the wall display. The display had lost Wi-Fi after a channel change. The controller itself was fine and kept its schedule.
- **05/05:** The outdoor humidity probe reported a flat line for two days. Spiders had nested in the shield. The probe was cleaned and the shield now has a finer mesh.
- **16/08:** A delivery van damaged the conduit at the loading door. The cable was not cut. A steel guard was installed the next day.
- **25/10:** A contractor unplugged the network cabinet to use the socket for a pressure washer. The socket now has a locked cover and a printed label.
- **22/11:** One circulation pump became loud at start-up. The bearing was worn. The pump was swapped with the shelf spare and a new spare was ordered.
