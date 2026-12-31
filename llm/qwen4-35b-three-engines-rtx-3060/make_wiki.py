#!/usr/bin/env python3
"""Build the test data: a wiki for a company that does not exist, 8 questions and the answer key.

Everything is generated from the tables below, so the answer key cannot drift from the pages.
Output: wiki/*.md, prompts.json (what the model sees), key.json (what the scorer sees).
"""
import json, random
from pathlib import Path

HERE = Path(__file__).parent
FIELDS = "code name region uplink model fw mqtt client poll backup keep bhost dbport irr_cron irr_min valve relay hold lowc cams nvr footage ec zones".split()
ROWS = [
 ("MBN","Millbrook North","Valley","fibre","HC-310","5.0.4",8883,"mbn-ctl-01",20,"40 1 * * *",21,"vault-02",5433,"15 5 * * 2,5",35,4710,3,90,6,8,"nvr-mbn",30,"2.1",14),
 ("MBS","Millbrook South","Valley","fibre","HC-310","5.0.4",8884,"mbs-ctl-01",25,"10 2 * * *",28,"vault-03",5434,"45 5 * * 2,5",40,4712,5,120,7,6,"nvr-mbs",45,"2.3",12),
 ("ACE","Ashcombe East","Hills","fibre","HC-220","4.2.3",8885,"ace-ctl-02",15,"25 3 * * *",14,"vault-01",5435,"30 4 * * 1,3",25,4720,2,60,5,10,"nvr-ace",21,"1.9",18),
 ("ACW","Ashcombe West","Hills","fibre","HC-310","5.0.4",8886,"acw-ctl-04",45,"50 3 * * *",35,"vault-04",5436,"20 4 * * 1,3",30,4722,6,150,8,9,"nvr-acw",60,"2.0",16),
 ("THU","Thornley Upper","Hills","LTE","HC-220","4.2.3",8887,"thu-ctl-01",30,"5 1 * * *",21,"vault-02",5437,"10 6 * * 3,6",20,4730,4,75,4,5,"nvr-thu",30,"1.8",9),
 ("THL","Thornley Lower","Hills","LTE","HC-220","4.2.3",8888,"thl-ctl-01",35,"35 2 * * *",21,"vault-03",5438,"40 6 * * 3,6",22,4732,None,None,None,4,"nvr-thl",14,"1.7",8),
 ("LKS","Larkspur","Coast","fibre","HC-400","6.1.0",8889,"lks-ctl-03",10,"55 0 * * *",42,"vault-01",5439,"5 4 * * 1,4",55,4741,1,45,9,12,"nvr-lks",90,"2.4",22),
 ("OKR","Oakridge","Valley","fibre","HC-310","5.0.4",8890,"okr-ctl-01",20,"20 1 * * *",28,"vault-04",5440,"50 5 * * 2,6",33,4743,7,100,6,11,"nvr-okr",None,"2.2",15),
 ("FNW","Fenwick","Coast","LTE","HC-220","4.1.7",8891,"fnw-ctl-01",60,"45 3 * * *",14,"vault-02",5441,"25 6 * * 1,5",18,4745,2,80,5,3,"nvr-fnw",14,"1.6",7),
 ("PLM","Pellham","Valley","fibre","HC-310","5.0.4",8892,"plm-ctl-02",30,"15 2 * * *",30,"vault-03",5442,"35 4 * * 2,4",28,4747,3,110,7,7,"nvr-plm",30,"2.1",13),
 ("GRW","Greywater","Coast","fibre","HC-400","6.1.0",8894,"grw-ctl-01",15,"30 0 * * *",35,"vault-01",5443,"55 4 * * 1,6",48,4749,8,55,8,14,"nvr-grw",60,"2.5",24),
 ("JNF","Juniper Flats","Plains","LTE","HC-400","6.1.0",8895,"jnf-ctl-02",40,"0 4 * * *",25,"vault-04",5444,"0 5 * * 3,7",38,4751,5,130,3,6,"nvr-jnf",28,"2.0",11),
]
S = {r[0]: dict(zip(FIELDS, r)) for r in ROWS}

INCIDENTS = [
 "Condensation in the junction box behind bay 2 tripped the residual current breaker. The electrician resealed the gland and added a drain hole. No data was lost.",
 "A contractor unplugged the network cabinet to use the socket for a pressure washer. The socket now has a locked cover and a printed label.",
 "The outdoor humidity probe reported a flat line for two days. Spiders had nested in the shield. The probe was cleaned and the shield now has a finer mesh.",
 "The greenhouse shade motor ran against its end stop. The limit switch had slipped. It was fixed with thread lock and is now part of the monthly check.",
 "Growers saw stale readings on the wall display. The display had lost Wi-Fi after a channel change. The controller itself was fine and kept its schedule.",
 "One circulation pump became loud at start-up. The bearing was worn. The pump was swapped with the shelf spare and a new spare was ordered.",
 "A firmware dialog waited for a key press after a power cut, so the panel did not come back alone. The panel setting for unattended start is now on.",
 "The leak sensor under the mixing bench alarmed three nights in a row. The cause was a hose used for floor cleaning, not a leak.",
 "The clock on the wall panel drifted by several minutes, because the time server name was mistyped. The name was corrected and checked on all panels.",
 "Algae blocked the inlet filter and the flow reading dropped slowly over a week. The filter is now rinsed on the first Monday of each month.",
 "A delivery van damaged the conduit at the loading door. The cable was not cut. A steel guard was installed the next day.",
 "The vent actuator in the propagation bay stuck half open during a storm. The gear was greased, and the storm checklist now names this actuator.",
 "A grower reported wrong units on a printed report. The report template used the old unit label. The stored values were correct.",
 "The UPS battery failed its self-test. The battery was replaced under warranty, and the old unit went to recycling.",
]
DAYS = {"1":"Mon","2":"Tue","3":"Wed","4":"Thu","5":"Fri","6":"Sat","7":"Sun"}

def hhmm(cron):
    m, h = cron.split()[:2]
    return f"{int(h):02d}:{int(m):02d}"

def site_page(s):
    rnd = random.Random(s["code"])
    inc = rnd.sample(INCIDENTS, 5)
    months = sorted(rnd.sample(range(1, 12), 5))
    out = [f"""# Site: {s['name']} ({s['code']})

Page id: site-{s['code'].lower()}. Owner: site operations. Last full review: 14 October 2026.

{s['name']} is a production greenhouse in the {s['region']} region. It has {s['zones']} irrigation zones and one plant room. The plant room holds the climate controller, the mixing tanks and the network cabinet. Growers use the wall panel for daily work. Only site operations may change the settings on this page.

## Equipment

| Item | Value |
|---|---|
| Climate controller | {s['model']} |
| Installed firmware | {s['fw']} |
| Uplink | {s['uplink']} |
| Irrigation zones | {s['zones']} |
| Alarm relay board | fitted, 8 channels |
| Camera recorder | {s['nvr']} |
| UPS | 1500 VA, tested every quarter |

The controller sits on the left rail of the plant room cabinet. The spare parts shelf holds one probe set, two valve coils and one power supply. If you take a part from the shelf, write it in the parts log on the same day.

## Telemetry

The controller publishes readings to the company broker. The connection uses TLS, and the client certificate is stored on the controller.

| Setting | Value |
|---|---|
| Broker host | broker.fernhollow.example |
| MQTT port | {s['mqtt']} |
| Client id | {s['client']} |
| Poll interval | {s['poll']} seconds |
| Topic root | fernhollow/{s['code'].lower()}/climate |

Each site has its own listener port, so that one noisy site cannot fill the queue of another site. Do not copy the port or the client id from another site. Two controllers with the same client id disconnect each other in a loop.

## Backup

The site database holds climate history, dosing records and the irrigation program. The backup job runs on the site server from cron.

| Setting | Value |
|---|---|
| Schedule (cron, local time) | {chr(96)}{s['backup']}{chr(96)} |
| Retention | {s['keep']} days |
| Backup host | {s['bhost']} |
| Database port | {s['dbport']} |

The job writes a checksum file next to each dump. A dump without a checksum file is incomplete and must not be used for a restore.

## Irrigation program

| Setting | Value |
|---|---|
| Main run (cron, local time, 1 = Monday) | {chr(96)}{s['irr_cron']}{chr(96)} |
| Duration | {s['irr_min']} minutes |
| Valve controller port | {s['valve']} |
| Nutrient strength target | EC {s['ec']} |

The main run waters all zones in sequence. Growers can start an extra run from the wall panel, but the extra run stops after ten minutes. Hand watering does not appear in the dosing record.
"""]
    if s["relay"] is not None:
        out.append(f"""## Alarm relay

The relay board drives the siren and the dialler. These values are set per site.

| Setting | Value |
|---|---|
| Relay channel | {s['relay']} |
| Hold-off before alarm | {s['hold']} seconds |
| Low temperature limit | {s['lowc']} C |

Test the relay on the first working day of each month. Tell the growers before the test, because the siren is loud.
""")
    foot = f"| Footage retention | {s['footage']} days |\n" if s["footage"] is not None else ""
    out.append(f"""## Cameras

| Setting | Value |
|---|---|
| Camera count | {s['cams']} |
| Recorder | {s['nvr']} |
{foot}
The cameras cover the doors, the loading area and the plant room. They do not cover the break room. Requests for footage go to the security desk.

## Access

The plant room has a key safe at the side door. The code changes every quarter and is in the password manager, not on this page. Visitors sign the paper list at the entrance. Contractors need a site escort in the plant room.

## Incident history, 2026
""")
    out += [f"- **{d:02d}/{m:02d}:** {t}" for m, d, t in zip(months, rnd.sample(range(1, 28), 5), inc)]
    return "\n".join(out) + "\n"

SHARED = {
"firmware-policy": """# Controller firmware policy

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
""",
"escalation-matrix": """# Alarm escalation matrix

Page id: escalation-matrix. Owner: operations desk. Reviewed 3 November 2026.

Use this page to decide who to call. First find the severity. Then find the region of the site on its site page. Then read the contact table.

## Severity

| Alarm | Base severity |
|---|---|
| Reservoir level below 20 % | S2 |
| Reservoir level below 40 % | S3 |
| Air temperature under the site limit | S2 |
| Controller offline for more than 30 minutes | S3 |
| Fire panel signal | S1 |
| Camera offline | S4 |

Between 22:00 and 06:00 local time, raise the severity by one level. S3 becomes S2, and S2 becomes S1. S1 stays S1. The reason is that fewer people are on site at night, and a problem grows before somebody sees it.

## Response times

| Severity | First response | Escalate to the duty manager after |
|---|---|---|
| S1 | 10 minutes | 20 minutes |
| S2 | 30 minutes | 60 minutes |
| S3 | 120 minutes | 240 minutes |
| S4 | next working day | not escalated |

## First contact by region

| Region | S1 extension | S2 extension | S3 and S4 extension |
|---|---|---|---|
| Valley | 6110 | 6120 | 6130 |
| Hills | 6210 | 6220 | 6230 |
| Coast | 6310 | 6320 | 6330 |
| Plains | 6410 | 6420 | 6430 |

Write the time of each call in the alarm record. If the first contact does not answer, call again after five minutes, then use the escalation time in the table. Do not call a grower at home. Growers are not part of the on-call plan.
""",
"backup-standard": """# Backup and restore standard

Page id: backup-standard. Owner: platform team. Reviewed 9 September 2026.

Every site makes one full database dump per day. The schedule, the retention, the backup host and the database port differ per site and are on the site page. There are no company-wide defaults for these four values.

## Before a restore

1. Tell the growers. The wall panel shows no history during a restore.
2. Stop the telemetry service on the site server, so that no new rows arrive.
3. Pick the newest dump that has a checksum file. Verify the checksum.
4. Check that the disk has free space of at least twice the dump size.

## Restore

1. Copy the dump from the backup host of the site to the site server.
2. Create an empty database with a temporary name.
3. Load the dump into the temporary database through the database port of the site.
4. Compare the row count of the climate table with the count in the checksum file.
5. Rename the old database, then rename the temporary database to the live name.
6. Start the telemetry service. Watch the log for two poll intervals.

Keep the old database for seven days, then delete it. If the row counts differ, stop and call the platform team. Never load a dump from one site into the database of another site. The zone numbers overlap, so the mistake is hard to see and hard to undo.

## Monthly test

Site operations restores one dump per month to the test server and records the result. A backup that nobody has restored is only a hope.
""",
"controller-replacement": """# Runbook: replace a climate controller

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
""",
"camera-policy": """# Camera policy

Page id: camera-policy. Owner: security desk. Reviewed 30 June 2026.

Cameras protect people, stock and equipment. They are not a tool to measure work speed. A sign at each entrance tells visitors about the cameras.

Footage retention is decided per site, together with the local works council. There is no company-wide number. The site page is the only valid source. If the site page does not state it, ask the security desk and do not assume the value of another site.

Only the security desk may export footage. An export needs a case number, a time range and a reason. The desk keeps a list of all exports. Police requests go to the legal team first.

Recorders are on their own network and have no route to the internet. Site operations replaces a failed disk within three working days. After a disk change, check that all cameras record again, and check the clock. A recorder with a wrong clock makes footage useless as evidence.

Cameras must not point at the break room, at changing rooms or at public roads. If a camera is moved, take a test picture and send it to the security desk.
""",
"alarm-relay-guide": """# Alarm relay guide

Page id: alarm-relay-guide. Owner: operations desk. Reviewed 17 July 2026.

All sites use the same relay board with eight channels. The channel, the hold-off time and the low temperature limit are different at each site, because the crops and the cabling are different. This guide does not list them. There is no default. A wrong channel can start the vents instead of the siren.

The hold-off time stops short dips from causing an alarm. For example, a door that stays open during a delivery cools one probe for a moment. A long hold-off hides a real failure, so the grower and site operations choose the value together.

To test the relay, tell the growers, select the channel on the board, press the test key and listen for the siren. Then check that the dialler called the operations desk. Reset the board. Write the test in the alarm record.

If the siren does not sound, check the fuse on the board, then the 24 V supply, then the cable. Do not bridge the relay by hand. If the dialler does not call, check the SIM card. The desk can send a test call to the dialler.
""",
"change-log": """# Change log, controllers and telemetry

Page id: change-log. Owner: platform team. Newest entry first.

Each entry is a completed change. Site pages are updated at the next full review, so an entry with a later date than the review is more current than the site page.

- **CHG-1187, 12 December 2026, Juniper Flats:** the wall panel was replaced with the larger model. No settings changed.
- **CHG-1181, 4 December 2026, Pellham:** the poll interval was set back to 30 seconds. The test with a shorter interval (CHG-1169) filled the queue. The MQTT port from CHG-1174 stays.
- **CHG-1178, 27 November 2026, Larkspur:** the UPS battery was replaced. No settings changed.
- **CHG-1174, 21 November 2026, Pellham:** the MQTT port was moved to 8893, because the old listener shared a rule with a retired test broker. The old port is closed.
- **CHG-1169, 16 November 2026, Pellham:** the poll interval was set to 12 seconds for a test.
- **CHG-1163, 6 November 2026, Millbrook North:** the network cabinet got a new fan. No settings changed.
- **CHG-1158, 29 October 2026, Greywater:** the reservoir level probe was replaced and calibrated. No settings changed.
- **CHG-1150, 20 October 2026, Oakridge:** two cameras were moved to cover the new loading door. The number of cameras did not change.

To add an entry, use the next free number, write the date, the site and the old and new state. Do not edit old entries. If a change is undone, write a new entry that names the first one.
""",
}

NC = "NOT_COVERED"
TIME, NUM, TXT = "HH:MM, 24-hour", "number only", "exact text from the page"
def q(id, kind, text, pages, fields): return dict(id=id, kind=kind, question=text, pages=pages, fields=fields)
def others(field, code, conv=str): return sorted({conv(s[field]) for c, s in S.items() if c != code and s[field] is not None} - ({conv(S[code][field])} if S[code][field] is not None else set()))
def f(answer, fmt, decoys=()): return dict(answer=str(answer), format=fmt, decoys=list(decoys))
def site(field, code, fmt, conv=str): return f(conv(S[code][field]), fmt, others(field, code, conv))
def missing(field, code, fmt): return f(NC, fmt, others(field, code))

QUESTIONS = [
 q("q1", "similar-sites", "The site server at Millbrook South died and I have to restore its database to a new server. Walk me through it, with the values for that site: when does the backup run, how long are dumps kept, where are they, and which database port do I use?",
   ["site-mbn","site-lks","site-mbs","backup-standard","site-okr","controller-replacement","site-plm"],
   {"backup_time": site("backup","MBS",TIME,hhmm), "retention_days": site("keep","MBS",NUM), "backup_host": site("bhost","MBS",TXT), "database_port": site("dbport","MBS",NUM)}),
 q("q2", "similar-sites", "I am at Ashcombe West with a dead climate controller and a box of spares. Which model do I need, and how do I get the new one talking to the broker? Give me the full procedure with the values for this site.",
   ["controller-replacement","site-ace","firmware-policy","site-thu","site-grw","site-jnf","site-acw"],
   {"controller_model": site("model","ACW",TXT), "mqtt_port": site("mqtt","ACW",NUM), "client_id": site("client","ACW",TXT), "poll_interval_s": site("poll","ACW",NUM)}),
 q("q3", "not-covered", "We had a cold night at Thornley Lower and the siren stayed silent. Explain how to check the alarm relay there, and give me the relay channel, the hold-off time and the low temperature limit that should be set.",
   ["site-thu","alarm-relay-guide","site-thl","site-ace","site-fnw","escalation-matrix","site-acw"],
   {"relay_channel": missing("relay","THL",NUM), "hold_off_s": missing("hold","THL",NUM), "low_temp_limit_c": missing("lowc","THL",NUM)}),
 q("q4", "not-covered", "Security wants a summary of the camera setup at Oakridge for an audit: how many cameras, which recorder, how long footage is kept, and who may export it. Write it so I can forward it.",
   ["site-okr","camera-policy","site-mbn","site-plm","site-mbs","backup-standard","site-lks"],
   {"camera_count": site("cams","OKR",NUM), "recorder": site("nvr","OKR",TXT), "footage_retention_days": missing("footage","OKR",NUM)}),
 q("q5", "exact-values", "I need to plan work around the main irrigation run at Larkspur. On which days and at what time does it start, how long does it run, and which port does the valve controller use? Also tell me what growers can and cannot do from the wall panel meanwhile.",
   ["site-grw","site-fnw","controller-replacement","site-lks","site-jnf","firmware-policy","site-okr"],
   {"start_time": site("irr_cron","LKS",TIME,hhmm), "days": f("Mon,Thu","three-letter day names, comma separated",["Tue,Fri","Mon,Wed","Wed,Sat","Tue,Sat","Mon,Fri","Tue,Thu","Mon,Sat","Wed,Sun"]), "duration_min": site("irr_min","LKS",NUM), "valve_port": site("valve","LKS",NUM)}),
 q("q6", "exact-values", "Telemetry from Pellham stopped after I re-entered the settings from the site page. Which MQTT port and poll interval should the controller use today, which change moved the port, and why were these values changed?",
   ["site-plm","controller-replacement","site-mbs","site-okr","change-log","site-mbn","site-jnf"],
   {"mqtt_port": f(8893,NUM,["8892"]), "poll_interval_s": f(30,NUM,["12"]), "port_change_id": f("CHG-1174","CHG-nnnn",["CHG-1181","CHG-1169"])}),
 q("q7", "two-pages", "Does the controller at Fenwick meet the firmware policy? If not, write the upgrade plan for that site: what is installed, what is required, which version comes in between, and how do I install it?",
   ["site-thl","site-fnw","site-ace","site-lks","site-thu","firmware-policy","site-grw"],
   {"installed_version": f("4.1.7",TXT,["4.2.3","5.0.4","6.1.0"]), "required_version": f("4.2.3",TXT,["5.0.4","6.1.0"]), "intermediate_version": f("4.2.0",TXT,["5.0.1","6.0.2","none"]), "install_method": f("USB","USB or OTA",["OTA"])}),
 q("q8", "two-pages", "It is 23:40 and the reservoir at Greywater reads 14 %. How serious is that, who do I call first, how fast must they respond, and when do I go to the duty manager? Explain how you got there.",
   ["escalation-matrix","site-jnf","site-fnw","alarm-relay-guide","site-lks","site-grw","change-log"],
   {"severity": f("S1","S1 to S4",["S2","S3"]), "first_contact_extension": f(6310,NUM,["6320","6330","6110","6210","6410"]), "first_response_min": f(10,NUM,["30","120"]), "escalate_after_min": f(20,NUM,["60","240"])}),
]

SYSTEM = """You are the wiki assistant of Fernhollow Greenhouses. A technician asks you a question. Answer only from the wiki pages in the message.

Rules:
- Write a complete answer that the technician can follow without opening the wiki. Name the page id in brackets after each fact, for example [backup-standard].
- Use the values of the site in the question. Never use a value from another site.
- If the pages do not contain a value, say so. Do not guess.
- If two pages disagree, use the most recent dated information.
- End with one line that starts with FINAL_ANSWER: and then a JSON object with exactly the requested keys. Use the string "NOT_COVERED" for a value that the pages do not contain. Write nothing after that line."""

def build():
    pages = {f"site-{c.lower()}": site_page(s) for c, s in S.items()} | SHARED
    prompts, key = [], []
    for i, x in enumerate(QUESTIONS):
        # Pad to a realistic size with other sites, half before and half after, so the key page sits early, middle or late.
        spare = [p for p in pages if p.startswith("site-") and p not in x["pages"]]
        spare = spare[i % len(spare):] + spare[:i % len(spare)]
        x["pages"] = spare[:2] + x["pages"] + spare[2:5]
        body = "\n\n---\n\n".join(pages[p] for p in x["pages"])
        want = "\n".join(f"- {k}: {v['format']}" for k, v in x["fields"].items())
        user = f"Wiki pages:\n\n{body}\n\n---\n\nQuestion: {x['question']}\n\nKeys for the FINAL_ANSWER line:\n{want}"
        prompts.append({"id": x["id"], "kind": x["kind"], "messages": [{"role": "system", "content": SYSTEM}, {"role": "user", "content": user}]})
        key.append({"id": x["id"], "kind": x["kind"], "fields": x["fields"]})
        for name, v in x["fields"].items():
            assert v["answer"] not in v["decoys"], (x["id"], name)
    (HERE / "wiki").mkdir(exist_ok=True)
    for name, text in pages.items(): (HERE / "wiki" / f"{name}.md").write_text(text)
    (HERE / "prompts.json").write_text(json.dumps(prompts, indent=1) + "\n")
    (HERE / "key.json").write_text(json.dumps(key, indent=1) + "\n")
    for p in prompts: print(p["id"], p["kind"], sum(len(m["content"]) for m in p["messages"]), "chars")

if __name__ == "__main__":
    build()
