# Connecting to the watch (adb over Wi-Fi)

adb ("Android Debug Bridge") is the tool a computer uses to install apps on an Android
device. A Wear OS watch can do this over Wi-Fi, so no cable is needed.

> **The one thing to understand:** the watch shows you **two different port numbers**.
> One is for **pairing** (done once, together with a 6-digit code).
> The other is for **connecting** (done every time).
> They have the same IP address but **different ports**, and they are **not interchangeable**.

![The two watch screens: one port for connecting, another port plus a code for pairing](../../docs/images/two-ports.png)

| | Where on the watch | What it shows | Used for | Command |
|---|---|---|---|---|
| **Connection address** | *Wireless debugging* screen | `IP address & port`, e.g. `192.168.1.50:41234` | connecting, **every session** | `adb connect 192.168.1.50:41234` |
| **Pairing address + code** | *Wireless debugging > Pair new device* | `Wi-Fi pairing code` `123456` and `IP address & port`, e.g. `192.168.1.50:37099` | pairing, **once per computer** | `adb pair 192.168.1.50:37099 123456` |

Both port numbers change every time you turn Wireless debugging on. The IP address
usually stays the same (it can change if your router gives the watch a new one).

---

## Step 1. Turn on developer options (once)

On the watch: **Settings > About watch > Software information**. Tap **Software version**
(Samsung) or **Build number** (other brands) **7 times**, until the watch says developer
mode is on. A new menu, **Developer options**, now appears at the bottom of Settings.

## Step 1b. Keep the watch awake (recommended)

When the watch goes to sleep it may turn off Wi-Fi, and Wireless debugging switches itself
off. The connection is then lost in the middle of the work (adb says *Connection refused*).

1. **Settings > Developer options > Stay awake while charging**: turn it on.
   It is near the top of Developer options. On a Swedish watch it is called *Vaken vid laddning*.
   (Technically: `adb shell settings get global stay_on_while_plugged_in` is not `0` when it is on.)
2. **Put the watch on its charger** while you work. The setting only has an effect while charging.

## Step 2. Turn on Wireless debugging (every session)

1. Make sure the watch is on the **same Wi-Fi network** as your computer.
2. **Settings > Developer options**: turn on **ADB debugging**.
3. In the same menu, turn on **Wireless debugging** and accept the question
   (*Allow wireless debugging on this network?*).
4. Tap **Wireless debugging** to open it. You now see the **connection address**:

   ```
   IP address & port
   192.168.1.50:41234        <- IP = 192.168.1.50, CONNECTION port = 41234
   ```
   Write it down. You need it in step 4.

Wireless debugging turns itself off after a while, when the watch restarts, or when it
leaves the Wi-Fi network. Then you repeat this step (and get a new connection port).

## Step 3. Pair (only the first time on each computer)

1. On the Wireless debugging screen, tap **Pair new device**.
2. A new screen shows the **pairing code** and the **pairing address**:

   ```
   Wi-Fi pairing code
   123456                    <- the CODE

   IP address & port
   192.168.1.50:37099        <- same IP, but a NEW port = the PAIRING port
   ```
3. On the computer, **right away** (the code expires within about a minute and when the
   screen closes), run:

   ```bash
   scripts/connect_watch.sh pair 192.168.1.50:37099 123456
   #                             ^ IP:PAIRING port   ^ code
   ```
   Same as `adb pair 192.168.1.50:37099 123456`. It answers *Successfully paired*.
4. The pairing screen closes. The watch now lists your computer under *Paired devices*.

**Common mistake:** using the connection port (41234) with `pair`, or the pairing port
(37099) with `connect`. Pairing only works with the port on the *Pair new device* screen,
and connecting only works with the port on the main *Wireless debugging* screen.

## Step 4. Connect (every session)

Let the script find the watch on the network:

```bash
scripts/connect_watch.sh
```

If that finds nothing (some routers block the discovery), use the **connection address**
from step 2:

```bash
scripts/connect_watch.sh 192.168.1.50:41234
#                        ^ IP:CONNECTION port (main Wireless debugging screen)
```
Same as `adb connect 192.168.1.50:41234`. It answers *connected to 192.168.1.50:41234*.

Check with `adb devices`: the watch should be listed as `device`.
If it says `unauthorized`, look at the watch and accept the prompt.

## When you ask Claude to do it

Claude will ask you to:
1. turn on Wireless debugging and say when it is done;
2. **only if it cannot connect**: send the **pairing code** and the **pairing IP:port** from the
   *Pair new device* screen, or the **connection IP:port** from the main screen.
   Say which one you are sending, e.g. *"pairing: 192.168.1.50:37099 code 123456"*.

## Tips

- Give the watch a **fixed IP** in your router (DHCP reservation). Note that many watches
  use a randomized, per-network Wi-Fi MAC address: reserve the address shown under the
  watch's Wi-Fi details, not the one printed on the box.
- Sometimes the network discovery lists two ports for the watch; the script tries each.

## Safety

While Wireless debugging is on, a computer that is paired with the watch can install
software on it. Turn it off when you are done. You can remove old pairings under
*Wireless debugging > Paired devices*.
