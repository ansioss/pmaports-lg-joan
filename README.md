# pmaports — LG V30 (`lg-joan`) Mainline Linux 7.3 & Hi-Res Quad-DAC OS

[![Status](https://img.shields.io/badge/Status-Development_Preview_(Source--Only)-F59E0B)](https://github.com/ansioss/lg-v30-mainline)
[![Kernel](https://img.shields.io/badge/linux--lg--joan-7.3.0--r5-FCC624?logo=linux&logoColor=black)](https://github.com/ansioss/linux-lg-joan)
[![UI](https://img.shields.io/badge/UI-KDE_Plasma_Mobile_6.8_%7C_Phosh-1D99F3?logo=kde&logoColor=white)](device/testing/device-lg-joan)
[![UCM](https://img.shields.io/badge/alsa--ucm--conf--lg--joan-1.0--r22-10B981)](device/testing/alsa-ucm-conf-lg-joan)
[![Device](https://img.shields.io/badge/device--lg--joan-1--r44-008080)](device/testing/device-lg-joan)
[![Docs](https://img.shields.io/badge/Docs-lg--v30--mainline-3B82F6)](https://github.com/ansioss/lg-v30-mainline)

Nura (`postmarketOS`) `pmaports` tree for the **LG V30 (`lg-joan`, `MSM8998`)** — pairing **Mainline Linux `7.3.0`**, a low-jitter **ESS SABRE `ES9218P` Quad-DAC** audio stack, event-driven screen-off power management, and a heavily refined **KDE Plasma Mobile `6.8`** daily-driver UX across all V30 hardware variants.

> [!IMPORTANT]
> **Development Preview (Source-Only):** Packages live under `device/testing` and are built from source via `pmbootstrap` (no prebuilt release images yet). Hardware-verified on `LG-H930`; full architecture notes, LineageOS Dual-Boot helper, and open items live in **[`ansioss/lg-v30-mainline`](https://github.com/ansioss/lg-v30-mainline)**.

---

## Packages in `device/testing/`

| Package | Version | Target & Role |
|---|---|---|
| `device-lg-joan` (`+ -common`, `-plasma-mobile`, `-phosh`) | `1-r44` | `LG-H930`, `H930DS` (Dual-SIM), `H930G`/`H930D` + shared Quad-DAC, power, Wi-Fi & Plasma Mobile `6.8` stack |
| `device-lg-joan-us998` | `1-r1` | North American `US998` and WTF-unlocked `H931`/`H933`/`VS996`/`LS998`/`AS998` (`msm8998-lg-joan-us998`) |
| `device-lg-joan-h932` | `1-r19` | Exact T-Mobile `LG-H932` (distinct bootloader keys + `firmware-lg-joan-h932`, full shared UX/DAC stack) |
| `linux-lg-joan` | `7.3.0-r5` | Mainline Linux `7.3.0` kernel ([`ansioss/linux-lg-joan`](https://github.com/ansioss/linux-lg-joan)) with `-h930`, `-h930ds`, `-h932`, `-us998` DTBs |
| `alsa-ucm-conf-lg-joan` | `1.0-r22` | ALSA UCM2 & WirePlumber rules (`44.1–384 kHz` `S32LE`, `-2.75 dB` pre-OSF float headroom, auto impedance reset) |
| `firmware-lg-joan` | `1.0-r11` | Text-only firmware recipe (**zero proprietary blobs in Git**), complemented on-device by `joan-extract-modem-fw` |
| `joan-imsd`, `lg-joan-volte`, `lg-joan-cellular-data` | — | 3GPP IMS VoLTE daemon and `464XLAT` (`clatd`) cellular data |

---

## Key Refinements Packaged Here

### Quad-DAC & Audio (`ES9218P` + `PipeWire`)
- **Native `44.1 – 384 kHz` clock switching** — `24-bit` I2S locked to the dedicated `45.1584 MHz (M/1)` local crystal (`< 1 ppm` `dpll_num` rate stability at `DPLL BW = 2`, `HPAHiQ` Class-AB bias, uncolored ESS reference filtering).
- **Pre-FIR intersample headroom & stall-free DSP** — `-2.75 dB` (`0.729`) default 32-bit float stream headroom upstream of the `8×` oversampling filter + deadlock-free `Q6ASM` ring pointers (`headroom = 6240`, `2048`-frame deep buffer).
- **Smart impedance staging & hardware volume** — Auto `HiFi1` (`< 60 Ω`), **true `2.0 Vrms` `HiFi2`** (`60–799 Ω`), and `AUX` (`≥ 800 Ω`) with `0.5 dB` L/R silicon balance, pop-free bypass, cold-boot/studio-TRS settle, and `< 1.5 s` jack micro-bounce hold.

### KDE Plasma Mobile 6.8 UX
- **Native *Quad-DAC & Hardware* app** — Kirigami 6 UI (`joan-dap-settings`, idle-paused) with touch selector sheets and warning-gated Expert controls for live `Ω` / `kHz` / `DPLL` telemetry, 8 ESS filters, gain, charge limit, Qi, lock mode, 5 GHz country code, and DTB variant selection.
- **Instant `< 0.3 s` wake & smooth gestures** — `FTS3670` fast-wake + zero-polling `joan-touch-boostd` + library preloader, `4×` (`360×720`) OLED scaling, spring/momentum app switcher, held multi-touch contacts, and 3-stage right-edge Back (*OSK → menu → back*).
- **LockScreen, browser & RAM polish** — Swipe or lazy-PIN unlock (`joan-lock-mode`), cover-glow LockScreen media card & volume OSD pill, `4 %` volume steps, Firefox Pull-to-Refresh + top URL bar + `194 fps` Venus decode, `vm.swappiness=25` (`+1.2 GB` free RAM), and `joan-dap-profile` SIM-less mode.

### Power, Display, Storage & Zero-Fork Helpers
- **Event-driven runtime & battery efficiency** — `uclamp_min_rt=0` (`~95 %` `300 MHz` CPU residency during Quad-DAC streaming), zero-polling `inotify`/`netlink` daemons, `806 MHz` screen-off Gold cap + `cgroup.freeze` background app freezer, `80 %` wall-power bypass (`~0 mA` cell current), KDE Charge Limit slider, and `IDTP9223` Qi receiver with **zero periodic idle I2C polling**.
- **Display, DP, `UFS HS-Gear3` & `s2idle`** — True `1.369 GHz` 10nm DSI PLL (`2×` overclock fixed) + QHD/FHD DSC, runtime USB3 ↔ DisplayPort Alt-Mode, `UFS 2.1 HS-Gear3` + weekly `fstrim`, clean `s2idle` + WPA EAPOL rekey wake, and hang-free `joan-qcom-shutdown`.
- **On-device onboarding helpers** — Factory `FTM` Wi-Fi/BT MACs (`joan-ftm-mac`), auto 5 GHz regdomain (`joan-regdomain`), on-device firmware extractor (`joan-extract-modem-fw`), Pie baseband check (`joan-check-bootloader`), and live DTB switcher (`joan-select-variant`).

---

## Quick Build (`pmbootstrap >= 3.11.0`)

```sh
git clone -b joan/v7.3 https://github.com/ansioss/pmaports-lg-joan.git
git -C pmaports-lg-joan remote add upstream https://gitlab.nura.eco/nura/pmaports.git
git -C pmaports-lg-joan fetch --depth 1 upstream main

# Choose vendor: lg | codename: joan, joan-us998, or joan-h932 | ui: plasma-mobile
pmbootstrap -p "$PWD/pmaports-lg-joan" init
pmbootstrap config aports "$PWD/pmaports-lg-joan"

# Internal UFS 2.1 split images (4096-byte sectors):
pmbootstrap install --split

# Or non-destructive microSD image (512-byte sectors — flag required):
pmbootstrap install --no-split --sector-size 512
```

> [!TIP]
> Switch variant DTB in `/boot/boot.img` on-device without rebuilding: `sudo joan-select-variant {h930|h930ds|us998|h932}` (or via **Quad-DAC & Hardware**; flashes `PARTLABEL=boot` automatically when `deviceinfo_flash_kernel_on_update="true"` is enabled on internal UFS, then reboot). Run `pmbootstrap zap` before building `--android-recovery-zip`.

- **Architecture, LineageOS Dual-Boot Helper & OTA Guide:** [`ansioss/lg-v30-mainline`](https://github.com/ansioss/lg-v30-mainline) (`master`)
- **Mainline Linux 7.3.0 Kernel:** [`ansioss/linux-lg-joan`](https://github.com/ansioss/linux-lg-joan) (`joan/v7.3`)
- **Maintainer & Development (`7.3.0-r5`, H930/H930DS, Quad-DAC, Power & Plasma Mobile 6.8):** [`AnsiOSS`](https://github.com/ansioss)
- **Foundational Upstream Credits:** [`ShapeShifter499/lg-v30-port`](https://github.com/ShapeShifter499/lg-v30-port), [`linux-lg-v30-joan`](https://github.com/ShapeShifter499/linux-lg-v30-joan), [`pmaports-lge-joan`](https://github.com/ShapeShifter499/pmaports-lge-joan)

---

# Nura aports repository

This repository contains the APKBUILD files for Nura-specific packages, along with the required patches and scripts, if any.

There are many more packages defined in the [Alpine Linux aports](https://gitlab.alpinelinux.org/alpine/aports/) on which these packages depend.

Helpful resources:

* [Issues](https://gitlab.postmarketos.org/postmarketOS/pmaports/-/work_items)
* [How to create a package](https://wiki.nura.eco/wiki/Create_a_package)
* [APKBUILD reference](https://wiki.alpinelinux.org/wiki/APKBUILD_Reference)
* [pmaports commit style](./COMMITSTYLE.md)
* [Approval rules](docs/merge-requests/approval-rules.md)
* [Alpine Linux aports](https://gitlab.alpinelinux.org/alpine/aports/)
* [Alpine Linux package search](https://pkgs.alpinelinux.org/packages)
* [postmarketOS package search](https://pkgs.nura.eco/packages)

## Git Hooks

You can find some useful git hooks in the `.githooks` directory.
To use them, run the following command after cloning this repository:

```sh
git config --local core.hooksPath .githooks
```
