# Controller firmware policy

Page id: firmware-policy. Owner: platform team. Effective from 1 November 2026.

This page says which firmware each climate controller must run, and how to install it. A controller below the required version must be upgraded before the end of the quarter.

| Controller model | Required version | Intermediate version | When the intermediate is needed |
|---|---|---|---|
| HC-220 | 4.2.3 | 4.2.0 | installed version is below 4.2.0 |
| HC-310 | 5.0.4 | 5.0.1 | installed version is below 5.0.0 |
| HC-400 | 6.1.0 | 6.0.2 | installed version is below 6.0.0 |

The intermediate version changes the layout of the settings store. If you skip it, the controller starts with factory settings and the irrigation program is lost.

## Install method

- Sites with a **fibre** uplink use the over-the-air method (OTA). The platform team starts it from the fleet console.
- Sites with an **LTE** uplink use a USB stick. The image is too large for the LTE data plan, and a broken download once left a controller in recovery mode.

## Steps

1. Export the settings from the wall panel and save the file on the site server.
2. Stop the irrigation program. Wait until all valves show closed.
3. Install the intermediate version if the table asks for it. Let the controller restart twice.
4. Install the required version.
5. Compare the settings with the export. Start the irrigation program again.
6. Update the installed firmware on the site page.

An upgrade takes about 25 minutes per version. Do not upgrade during the main irrigation run. If the controller does not return after 15 minutes, hold the reset key for ten seconds and call the platform team. Do not install an older version over a newer one. The settings store cannot be converted back.
