# pmaports — LG V30 (`lg-joan`) Mainline 7.3 & Hi-Res Quad-DAC Fork

[![Status](https://img.shields.io/badge/Status-Development_Preview_(Source--Only)-F59E0B)](https://github.com/ansioss/lg-v30-mainline)
[![Kernel](https://img.shields.io/badge/linux--lg--joan-7.3.0--r4-FCC624?logo=linux&logoColor=black)](https://github.com/ansioss/linux-lg-joan)
[![UI](https://img.shields.io/badge/UI-KDE_Plasma_Mobile_6.8_%7C_Phosh-1D99F3?logo=kde&logoColor=white)](device/testing/device-lg-joan)
[![UCM](https://img.shields.io/badge/alsa--ucm--conf--lg--joan-1.0--r21-10B981)](device/testing/alsa-ucm-conf-lg-joan)
[![Device](https://img.shields.io/badge/device--lg--joan-1--r43-008080)](device/testing/device-lg-joan)
[![Architecture](https://img.shields.io/badge/Docs-lg--v30--mainline-3B82F6)](https://github.com/ansioss/lg-v30-mainline)

**Goal:** Turn the LG V30 (`joan`) into a reliable, power-efficient, user-friendly Mainline Linux handheld and audiophile Hi-Res DAP — combining upstream kernel drivers and bit-exact `ES9218P` Quad-DAC playback with a responsive, modern mobile UI.

A fork of [Nura (postmarketOS) `pmaports`](https://gitlab.nura.eco/nura/pmaports) carrying the Mainline Linux `7.3.0` kernel, ESS SABRE `ES9218P` Quad-DAC audio stack, KDE Plasma Mobile `6.8` gesture/media/responsiveness integration, `UFS 2.1 HS_GEAR3` + `s2idle` power management, and device packages for the **LG V30 (`lg-joan`, `MSM8998`)**. Upstream's `pmaports` README follows at the bottom.

> [!IMPORTANT]
> **Active Development Preview (Source-Only):** These packages live under `device/testing` and are built from source via `pmbootstrap` — **no prebuilt end-user release images are published yet**. Hardware-verified on `LG-H930`; `US998` and `H932` remain build-verified only. See [`ansioss/lg-v30-mainline`](https://github.com/ansioss/lg-v30-mainline) for full architecture notes and open items.

| Package | Purpose |
|---|---|
| `device/testing/device-lg-joan` (`1-r43`) | `LG-H930` (EU), `US998`, `H932PR`, and other non-H932 models — bit-exact PipeWire clock switching (`44.1–384 kHz`), factory `FTM` Wi-Fi/BT MAC loader (`joan-ftm-mac`), touch/power-key boost & library preloader, Firefox mobile gestures, and subpackages `-plasma-mobile` (KDE Plasma Mobile `6.8`) & `-phosh` |
| `device/testing/device-lg-joan-h932` (`1-r18`) | Exact T-Mobile `LG-H932` only (distinct secure-boot signing keys) — selects `msm8998-lg-joan-h932` DTB and `firmware-lg-joan-h932` |
| `device/testing/linux-lg-joan` (`7.3.0-r4`) | Mainline Linux `7.3.0` kernel pinned to [`ansioss/linux-lg-joan`](https://github.com/ansioss/linux-lg-joan) (`joan/v7.3`), installing `msm8998-lg-joan.dtb` plus `-h930`, `-h932`, and `-us998` variant DTBs |
| `device/testing/alsa-ucm-conf-lg-joan` (`1.0-r21`) | ALSA UCM2 & WirePlumber rules for native `ES9218P` `Hi-Fi DAC` routing (`44.1–384 kHz` `S32LE`, `M/1` `45.1584 MHz` clock, `-0.5 dB` master trim, `priority 1100`) and automatic `'Auto'` impedance gain reset |
| `device/testing/firmware-lg-joan` | Text-only firmware recipe fetching signed blobs at build time from `firmware-lge-joan-blobs` (**zero proprietary binaries stored in this repo**) |
| `device/testing/joan-imsd`, `lg-joan-volte`, `lg-joan-cellular-data` | 3GPP IMS SIP UA (VoLTE) and `464XLAT` (`clatd`) cellular data integration |

---

## Quick Build (`pmbootstrap`)

This tree is self-contained. You need `pmbootstrap` (`>= 3.11.0`), ~25 GB of free disk space, and an unlocked LG V30 (`H930` / `US998` via `fastboot` or recovery; `H932` via recovery zip / rooted `dd`).

### 1. Clone and Register Upstream `pmaports`

`pmbootstrap` requires a remote pointing to upstream `pmaports` so it can read `channels.cfg`:

```sh
git clone -b joan/v7.3 https://github.com/ansioss/pmaports-lg-joan.git
cd pmaports-lg-joan
git remote add upstream https://gitlab.nura.eco/nura/pmaports.git
git fetch --depth 1 upstream main
cd ..

pmbootstrap -p "$PWD/pmaports-lg-joan" init
pmbootstrap config aports "$PWD/pmaports-lg-joan"
```

When prompted by `pmbootstrap init`, choose:
- **Vendor:** `lg` *(packages were renamed `lge-joan` → `lg-joan` with `provides`/`replaces` upgrade paths)*
- **Codename:** `joan` (`H930`, `US998`, `H932PR`) or `joan-h932` (exact T-Mobile `H932` only)
- **User interface:** `plasma-mobile` (`systemd`, recommended) or `phosh` (`systemd`)

> [!NOTE]
> `device-lg-joan` defaults `deviceinfo_dtb` to `qcom/msm8998-lg-joan-h930` (`LG_joan_h930` WCN3990 calibration tag), while `linux-lg-joan` installs `-h930`, `-h932`, and `-us998` DTBs into `/boot/dtbs/qcom/`. `US998` users can optionally set `deviceinfo_dtb="qcom/msm8998-lg-joan-us998"` in `/etc/deviceinfo` prior to `boot-deploy`.

### 2. Build Internal UFS (`4096 B` Sectors) or microSD (`512 B` Sectors)

```sh
# Internal UFS 2.1 split images (4096-byte logical sectors):
pmbootstrap install --split

# Non-destructive microSD card image (512-byte logical sectors — flag required!):
pmbootstrap install --no-split --sector-size 512
```

> [!WARNING]
> **Recovery zips (`--android-recovery-zip`):** Always run `pmbootstrap zap` before building a recovery zip so the chroot does not inherit disk-image `UUID=` `/etc/fstab` entries or `pmos_root_uuid=` kernel parameters.

---

## Hardware & Feature State (`linux-lg-joan 7.3.0-r4`)

| Subsystem | State (`Linux 7.3.0 #5-lg-joan`) |
|---|---|
| **Hi-Fi Quad-DAC (`ES9218P`)** | Local `45.1584 MHz` crystal (`Full M/1` gear, `-0.5 dB` master trim, `Apodizing Fast Roll-Off 2`), `44.1–384 kHz` 24-bit Q31-in-32-bit I2S (`DAC DPLL Lock` & `DAC Measured Rate mHz` telemetry), impedance-driven `'Auto'` gain (`< 60 Ω` `HiFi1` `-14 dB`, `60–799 Ω` **`HiFi2` `2.0 Vrms`**, `>= 800 Ω` `AUX` `-6 dB`) with 3.5 mm contact micro-bounce hold and soft-mute fades |
| **Mobile UX (`KDE Plasma Mobile 6.8`)** | `4×` (`360×720`) OLED scaling, `< 0.3 s` instant screen wake (`FTS3670` fast-wake + `joan-touch-boostd`), `60 fps` spring/momentum task switcher, Android-style Back/Forward/Menu/OSK edge gestures, Firefox Pull-to-Refresh & top URL bar, LockScreen media card & volume OSD pill, `4 %` volume steps, `joan-lock-mode {swipe\|pin}` |
| **Audio Codec (`WCD9340` + `TFA9872`)** | Tertiary MI2S speaker (`TFA9872`, async `SWS` startup), earpiece and microphones over `WCD9340` SLIMbus; balanced MBHC IRQs/MICBIAS2, volatile ADC/FSM readback, cold-boot plug detection, and `4 × 150 ms` studio-TRS Z-det settle |
| **Internal Storage (`UFS 2.1`)** | MSM8998 QMP PHY `HS_GEAR3 Rate B` SERDES calibration + scoped `ufs-qcom` SMD-RPM `avg_bw` vote + Samsung `KLUCG4J1ED-B0C1` `PA_SAVECONFIGTIME` quirk + runtime `HIBERN8` + SCSI `UNMAP` / weekly `fstrim` |
| **Power, `s2idle` & Charging** | Clean `s2idle` (`qcom-wdt`, `noirq` `vMPM`, active-only `XO_A`, `PM8998` DRMS, `IPA v3.1` GSI rollback); verified `500 mA` SDP clamp + `2.6 A` cell-friendly FCC ceiling; writable `pmi8998_fg` `charge_control_{start,end}_threshold` (KDE Charge Limit slider takes precedence over `/etc/joan-dap.conf` `80 %` fallback) |
| **Connectivity & Media** | `WCN3990` Wi-Fi (`LG_joan_{h930,h932,us998}` DT tags, factory `FTM` Wi-Fi/BT MACs via `joan-ftm-mac`, WoWLAN) & BT, `PN547` NFC (`neard`), `X16` LTE (`464XLAT` + VoLTE via `joan-imsd`), V4L2 FM tuner (`/dev/radio0`), 3 cameras via `libcamera`/Megapixels, Venus hardware video decode |

## Related Repositories

- **Architecture, Build/OTA Guide & Hardware Matrix:** [`ansioss/lg-v30-mainline`](https://github.com/ansioss/lg-v30-mainline) (`master`)
- **Mainline Linux 7.3.0 Kernel:** [`ansioss/linux-lg-joan`](https://github.com/ansioss/linux-lg-joan) (`joan/v7.3`)
- **Upstream Foundational Port Credits:** [`ShapeShifter499/lg-v30-port`](https://github.com/ShapeShifter499/lg-v30-port), [`ShapeShifter499/linux-lg-v30-joan`](https://github.com/ShapeShifter499/linux-lg-v30-joan), [`ShapeShifter499/pmaports-lge-joan`](https://github.com/ShapeShifter499/pmaports-lge-joan)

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
