# Runbook: replace a climate controller

Page id: controller-replacement. Owner: platform team. Reviewed 22 August 2026.

Use this runbook when a controller is dead or must be swapped. The model, port, client id and poll interval are on the site page. Use the values of the site where you work.

1. Put the site in manual mode at the wall panel. The valves close.
2. Photograph the wiring. Label each probe cable.
3. Switch off the breaker for the cabinet. Wait one minute.
4. Swap the controller for the same model. A different model needs a new wiring plan.
5. Switch the breaker on. Set the language, the clock and the site code.
6. Install the client certificate from the password manager.
7. Enter the broker host, the MQTT port and the client id of the site.
8. Set the poll interval of the site. A short interval on a slow link fills the queue.
9. Import the saved settings file. If there is no file, restore the irrigation program from the site database.
10. Check on the broker that readings arrive and that the client does not reconnect in a loop.
11. Leave manual mode. Stay on site for one full poll cycle of all zones.

If the client reconnects every few seconds, the old controller is still powered or another site uses the same client id. Remove power from the old unit first. If the broker refuses the connection, check the port, then the certificate date. Return the dead unit to the platform team with a note that describes the fault.
