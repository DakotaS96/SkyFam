# SkyFam

SkyFam is a self-hosted family dashboard designed for TVs, monitors, tablets, Raspberry Pis, and other always-on displays.
> **[Read why I built SkyFam →](AUTHOR_NOTE.md)**

It combines several family-oriented features into one place:

- Family dashboard
- FamilyChat
- Internet radio
- YouTube livestream support
- Manual Live Events
- Built-in browser games
- Photo slideshow
- Optional HTTPS access

## Documentation

- [User Guide](docs/USER_GUIDE.md) — everyday use, hidden controls, photo management, and Live Events
- [YouTube API Setup](docs/YOUTUBE_API_SETUP.md) — configure YouTube API access

![SkyFam dashboard](SkyFam3.png)

> **Project Status**
>
> SkyFam is currently in active testing and development.
>
> It is usable now, but installation steps and features may continue to change as testing continues.

---

# What You Need

## SkyFam Server

SkyFam currently targets **Debian 13 (Trixie)**.

It can run on a variety of hardware and virtualized environments, including:

- Physical PCs and mini PCs
- Raspberry Pi systems
- Virtual machines
- Proxmox VMs or LXCs
- Other Debian 13 systems

SkyFam has been successfully tested on the following server platforms:
- **Raspberry Pi 4**
- **Raspberry Pi 3B+**
- **Proxmox LXC container**

### Requirements

You will need:

- Internet access during installation
- Root access or a user with `sudo`
- Network access for devices that will connect to SkyFam
- Enough storage for photos, FamilyChat uploads, and videos

## Storage

The SkyFam application itself is not especially large, but uploaded media can use much more space over time.

SkyFam may store:

- Slideshow photos
- FamilyChat photos
- FamilyChat videos
- Other uploaded FamilyChat media

Suggested starting points:

- **20 GB free** for testing and light use
- **50 GB or more** for regular family photo use
- **100 GB or more** if FamilyChat will regularly receive photos and videos

Video uploads can consume storage quickly.

FamilyChat also includes an **automatic cleanup process for older uploaded files**, which helps prevent uploads from growing forever. However, you should still keep an eye on available disk space if your family shares a lot of media.

---

# Display Devices

The SkyFam server does not need to be connected directly to a TV or monitor.

Once SkyFam is running, almost any device with a web browser can display it.

Examples include:

- Raspberry Pi
- Windows PCs
- Linux PCs
- Laptops
- Tablets
- Kiosk computers connected to TVs or monitors

A Raspberry Pi works well as a dedicated SkyFam display.

The display device only needs network access to the SkyFam server.

Older Raspberry Pi models may work better with a lightweight browser or kiosk renderer instead of Chromium.

---

# Quick Install

These instructions are written for users who may have little or no experience with Linux or GitHub.

SkyFam currently supports **Debian 13 (Trixie)**.

## 1. Install Git

Log into your Debian 13 SkyFam server and run:

```bash
sudo apt update
sudo apt install -y git
```

Git is the program that downloads SkyFam from GitHub and allows you to retrieve future updates.

## 2. Download SkyFam

Run:

```bash
git clone https://github.com/DakotaS96/SkyFam.git
```

Then enter the SkyFam folder:

```bash
cd SkyFam
```

## 3. Run the Installer

Run:

```bash
sudo bash install.sh
```

The installer will:

- Verify Debian 13
- Install required packages
- Install SkyFam under `/opt`
- Create and start the SkyFam services
- Configure automatic cleanup for older FamilyChat uploads
- Ask you to create a SkyFam administrator password
- Optionally configure a YouTube Data API key
- Verify that Dashboard, FamilyChat, and Radio are responding

### Access Options

During installation, choose one of the following:

1. **Local network only**  
   Best if SkyFam will only be used at home.

2. **Tailscale private remote access**  
   Recommended if family members need access while away from home.

3. **Existing protected remote access**  
   For advanced users who already use something such as Cloudflare Access, an authenticated reverse proxy, or a private VPN.

> **Security:** SkyFam may contain private family messages, photos, and videos. Do not directly forward ports `5000`, `5050`, or `5080` through your router. HTTPS alone does not make SkyFam private.

See [Remote Access](#remote-access) for more information.

## 4. Open SkyFam

At the end of installation, SkyFam displays the local addresses for its services.

The main Dashboard normally uses:

```text
http://SERVER-IP:5000
```

For example:

```text
http://192.168.1.50:5000
```

Open that address from another computer, tablet, Raspberry Pi, kiosk device, or other web browser on the same network.

SkyFam also runs:

```text
FamilyChat: http://SERVER-IP:5050
Radio:      http://SERVER-IP:5080
```

Normally you will use the main Dashboard and access FamilyChat and Radio from there.

If you configured Tailscale during installation, the installer will also display the private Tailscale addresses you can use from approved remote devices.

That's it — SkyFam should now be running.

---

# Updating SkyFam

SkyFam is still under active development, so check the project notes before applying major updates.

If you installed SkyFam from GitHub, first go to the folder where you originally cloned the project:

```bash
cd SkyFam
```

Download the latest repository changes:

```bash
git pull
```

Some updates may require restarting services.

## YallBot Automatic Detection Upgrade

Existing SkyFam installations can receive the automatic
YallBot detection update without reinstalling SkyFam.

After pulling the latest repository changes, run:

    sudo bash update-yallbot.sh

This upgrade installs the required detection dependencies,
deploys the updated dashboard template, and enables the
daily 8:00 AM YallBot detection timer.

Existing administrator passwords, API keys, uploaded photos,
FamilyChat messages, radio settings, and public URLs are
not modified.

The previous dashboard template is backed up before deployment.
Custom dashboard template modifications may need to be reapplied.

The dashboard service will restart during the upgrade.


---

# Raspberry Pi Kiosk Use

A Raspberry Pi can be used as a dedicated SkyFam display.

The Raspberry Pi does **not** need to host the SkyFam server.

A typical setup looks like:

```text
SkyFam Debian Server
        |
      Network
        |
   Raspberry Pi
        |
   TV / Monitor
```

The Raspberry Pi simply opens the SkyFam dashboard in a browser.

For example:

```text
http://YOUR-SKYFAM-SERVER:5000
```

or your configured HTTPS address.

Older Raspberry Pi models may benefit from a lightweight browser or kiosk renderer rather than Chromium.

More detailed Raspberry Pi kiosk instructions are planned as testing continues.

---

# Administrator Features

SkyFam includes administrator features that are intentionally kept out of the normal dashboard interface.

To open the main SkyFam administrator page, press and hold the **YallBot** text in the upper-left corner of the embedded YallBot YouTube player.

The SkyFam Admin page includes:

- YouTube API settings
- Manual Live Event controls
- Change Admin Password

Internet radio settings are managed separately from the **Radio** window, but use the same SkyFam administrator password.

To upload slideshow photos, press and hold the **camera icon** on the SkyFam dashboard.

For instructions on using these features, see the [SkyFam User Guide](docs/USER_GUIDE.md).

During installation, SkyFam asks the administrator to create and confirm a password. Fresh installations do not use a default administrator password.

This password controls SkyFam's administrator features. It is separate from the Debian/Linux root password and does not provide access to the Linux root account.

Changing the SkyFam administrator password does **not** change the Linux root password.

The SkyFam administrator password is stored locally in:

```text
/etc/skyfam-admin.env
```

This file contains sensitive information and should never be uploaded to GitHub.

---

# YouTube Support

## Automatic YallBot Livestream Detection

SkyFam automatically detects the current national YallBot
livestream every morning at 8:00 AM (server local time).

- No YouTube API key is required.
- yt-dlp is the primary detection method.
- An optional YouTube API key provides fallback detection.
- API fallback searches are limited to one per Pacific Time day.
- Failed detection retains the last known video ID.
- Connected dashboards check for updated video IDs every minute.
- Ryan Hall live alert detection remains independent.

### Manually check for a new YallBot stream

    sudo systemctl start skyfam-yallbot.service

### View detection logs

    sudo journalctl -u skyfam-yallbot.service -n 30 --no-pager

### Update yt-dlp

If YouTube changes its website and detection stops working:

    sudo /opt/yallbot-venv/bin/python -m pip install --upgrade yt-dlp
    sudo systemctl start skyfam-yallbot.service

### Verify the scheduled check

    systemctl list-timers skyfam-yallbot.timer



SkyFam can optionally use the YouTube Data API for automatic livestream detection.

A YouTube API key is **not required** for the basic SkyFam dashboard. However, it is recommended for alerting when Ryan Hall goes live for severe weather streams.

For step-by-step instructions with screenshots, see:

[Create a YouTube Data API Key for SkyFam](docs/YOUTUBE_API_SETUP.md)

If configured, the API key is stored locally in:

```text
/etc/skyfam-youtube.env
```

The key can also be changed through the SkyFam administrator interface.

Never publish your YouTube API key.

---

# Manual Live Events

SkyFam allows an administrator to temporarily send a YouTube video or livestream to connected SkyFam displays.

Current features include:

- Password-protected Start Event
- Global Stop Event
- Local Close button on individual displays
- Return to YallBot in a paused state
- Twelve-hour failsafe for forgotten events

This can be useful for:

- Family events
- Graduation streams
- Weather coverage
- News events
- Sports or community streams
- Anything your family wants to watch together

---

# Photos and FamilyChat

SkyFam includes a photo slideshow and FamilyChat.

To upload photos to the slideshow, **press and hold the Camera button** on the SkyFam dashboard. This opens the photo upload window.

A normal click or tap on the Camera button opens the regular Photos view.

FamilyChat supports uploaded media such as photos and videos.

Because media can become much larger than the SkyFam application itself, available storage should be monitored on systems that receive a lot of uploads.

SkyFam includes an automatic cleanup process for older FamilyChat uploads to help manage storage.

Slideshow photos are intended to remain available until you remove them, so a large slideshow collection can also increase storage requirements over time.

## FamilyChat Moderation

Set the FamilyChat display name to `Silver` to reveal moderator delete controls. The first attempt to delete a message written by another user requires the existing SkyFam administrator password.

Successful authentication unlocks Silver moderator access for that browser session. Closing the browser ends the moderator session. Other FamilyChat users can delete only their own messages.

---

# Network Services

SkyFam runs three web services:

| Service | Port | Installation Folder |
|---|---:|---|
| Dashboard | 5000 | `/opt/dashboard` |
| FamilyChat | 5050 | `/opt/familychat` |
| SkyFam Radio | 5080 | `/opt/skyfam-radio` |

The installer creates these systemd services:

```text
dashboard.service
familychat.service
skyfam-radio.service
```

To check their status:

```bash
systemctl status dashboard
systemctl status familychat
systemctl status skyfam-radio
```

To restart the dashboard:

```bash
sudo systemctl restart dashboard
```

---

# Local Network Access

You do not need a domain name to use SkyFam.

If you choose:

```text
LAN access only
```

during installation, you can use the server's local IP address.

Example:

```text
http://192.168.1.50:5000
```

This is the easiest setup for initial testing.

---

# Remote Access

SkyFam can be accessed remotely in two main ways:

1. **Private remote access with Tailscale**
2. **Public HTTPS access using a domain name and reverse proxy**

## Recommended: Tailscale

For most families, **[Tailscale](https://tailscale.com/)** is the recommended remote-access method.

Tailscale creates a private network between your approved devices. This allows phones, tablets, laptops, and other devices to reach the SkyFam server while away from home without exposing SkyFam directly to the public internet.

This is a good choice if:

- SkyFam is intended mainly for your family
- You do not need completely public access
- You are comfortable installing Tailscale on the devices that need remote access
- You want a simpler security model

Once Tailscale is installed on the SkyFam server and your remote device, you can access SkyFam using the server's Tailscale IP address or MagicDNS hostname.

Example:

```text
http://skyfam-server:5000

# HTTPS and Reverse Proxies

SkyFam can optionally use HTTPS addresses such as:

```text
https://skyfam.example.com
https://chat.example.com
https://radio.example.com
```

The installer can configure Caddy automatically.

You can also use your own reverse proxy, including:

- Caddy
- Nginx
- Nginx Proxy Manager
- Traefik
- Cloudflare Tunnel
- Other reverse proxies

SkyFam's local backend addresses are:

```text
Dashboard:  http://127.0.0.1:5000
FamilyChat: http://127.0.0.1:5050
Radio:      http://127.0.0.1:5080
```

When using a reverse proxy, SkyFam stores your public URLs in:

```text
/etc/skyfam-public.env
```

Example:

```text
SKYFAM_DASHBOARD_URL=https://skyfam.example.com
SKYFAM_CHAT_URL=https://chat.example.com
SKYFAM_RADIO_URL=https://radio.example.com
```

---

# Private Configuration

Private configuration is intentionally stored outside the GitHub repository.

Examples include:

```text
/etc/skyfam-admin.env
/etc/skyfam-youtube.env
/etc/skyfam-public.env
```

These files should never be committed to GitHub.

Private runtime data such as:

- FamilyChat history
- Uploaded family photos
- Uploaded videos
- Personal configuration
- API keys
- Passwords

should also remain out of the public repository.

---

# Games and Third-Party Software

SkyFam includes several bundled open-source games and other third-party components.

Some have been modified for SkyFam's kiosk/dashboard environment.

Original authorship, licensing, source information, and SkyFam modification notes are documented in:

```text
THIRD_PARTY.md
```

Original license and notice files are preserved where provided by the original projects.

SkyFam modifications are not endorsed by the original authors unless specifically stated.

---

### Radio Browser Disclaimer

SkyFam can use the public [Radio Browser](https://www.radio-browser.info/) directory to help administrators find internet radio stations.

SkyFam is not affiliated with or endorsed by Radio Browser or any radio station listed through its service. Radio station names, logos, trademarks, programming, and audio streams belong to their respective owners.

Radio Browser provides station information and stream addresses, but the audio is delivered by the individual station providers. SkyFam does not host, operate, control, or guarantee the availability, accuracy, content, or reliability of third-party radio streams.

# Current Support

Current SkyFam server target:

```text
Debian 13 (Trixie)
```

Other Linux distributions may work, but Debian 13 is currently the supported installation target.

Raspberry Pi devices are supported as SkyFam display/kiosk devices.

SkyFam is still in testing, so feedback and bug reports are welcome.

---

# Reporting Problems

If you run into a problem, useful information includes:

- What you were trying to do
- What device you were using
- Debian version if the problem involves the server
- Any error shown on screen
- Relevant service status or log output

Please do **not** include passwords or API keys in bug reports.

---

# Credits and Licensing

SkyFam's original project code is licensed under the **GNU General Public License version 3 or later** (`GPL-3.0-or-later`).

If you distribute a modified version of SkyFam, you must make the corresponding source code available under the same license.

Bundled third-party components remain under their respective licenses.

See:

```text
THIRD_PARTY.md
```

for third-party projects, original authors, licensing, attribution, and SkyFam modification information.
