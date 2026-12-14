# ASUS battery charge limit (MyASUS-style)

Keeps the battery at 60%, 80%, or 100% on the ASUS TUF A15 (FA506ICB), using the
kernel's `/sys/class/power_supply/BAT*/charge_control_end_threshold` attribute.

The control lives in the battery panel in the Omarchy bar (click the battery
icon). A menu entry and a CLI are also provided.

## Install

```bash
sudo bash ~/Work/asus-battery-limit/install.sh
```

## Use

- Bar: click the battery icon → **CHARGE LIMIT** → 60% / 80% / 100%
- Menu: `Super` → search "battery limit" (or `omarchy menu summon battery-limit`)
- CLI: `battery-limit 60`, `battery-limit 80`, `battery-limit 100`
- Cycle: `battery-limit next`
- Status: `battery-limit status`

The chosen value is saved to `/etc/battery-charge-limit.conf` and re-applied at
boot and after resume (some firmware forgets the limit across power cycles).

## How the panel integration works

`omarchy plugin clone omarchy.power` created `~/.config/omarchy/plugins/sphyr.power/`
and switched the bar to it. That clone is user-owned, so Omarchy updates will
not overwrite the change. The trade-off is that upstream fixes to the stock
power widget no longer arrive automatically; re-clone or merge if that matters.

The widget reads the limit straight from sysfs (UPower can report stale values)
and writes through the `battery-limit` wrapper and the NOPASSWD root helper.

### Re-adding the control after an Omarchy update

`panel-charge-limit.patch` in this directory holds the full `Panel.qml` change.
If a stock power-widget update is worth taking, rebuild the clone and re-apply:

```bash
omarchy plugin remove sphyr.power
omarchy plugin clone omarchy.power          # creates sphyr.power again
cd ~/.config/omarchy/plugins/sphyr.power
patch -p1 < ~/Work/asus-battery-limit/panel-charge-limit.patch
omarchy restart shell
```

If the patch fails to apply, the snippet is small (a `chargeLimit` property,
`setChargeLimit()`, two `Process` blocks, and the `CHARGE LIMIT` row) and can be
merged by hand. `Model.js` is untouched, so only `Panel.qml` ever needs patching.

## Uninstall

Set the limit back to 100 first, if desired:

```bash
sudo /usr/local/bin/battery-charge-limit 100
```

Then:

```bash
sudo systemctl disable --now battery-charge-limit.service
sudo rm -f /usr/local/bin/battery-charge-limit \
           /etc/systemd/system/battery-charge-limit.service \
           /usr/lib/systemd/system-sleep/50-battery-charge-limit \
           /etc/sudoers.d/battery-charge-limit \
           /etc/battery-charge-limit.conf
sudo systemctl daemon-reload
rm -f ~/.local/bin/battery-limit

omarchy plugin enable omarchy.power   # switch the bar back to the stock widget
omarchy plugin remove sphyr.power
```

Also remove the `trigger.hardware.battery-limit*` entries from
`~/.config/omarchy/extensions/omarchy-menu.jsonc` if you added them.
