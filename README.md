# nexdev_crutchsystem

A framework-agnostic crutch system for FiveM. Players can equip an inventory crutch item, EMS can prescribe / remove crutches on patients, and a hospital medic NPC can remove crutches for a price. Drop-in compatible with any ambulance job that sets a recognized job name.

---

## Features

- **Usable inventory item** — toggle the crutch on/off; configurable use count before the item breaks
- **Combat / sprint lockout (optional)** — `Config.BlockCombat` disables punching, melee, aiming and shooting while crutched (drawn weapons are instantly holstered, so the crutch never drops); `Config.BlockSprint` disables sprinting
- **EMS prescribe / remove** — third-eye option on any player; takes a crutch from EMS inventory and force-equips the patient for a configurable duration
- **Auto-force support** — exposed `ForceCrutch` export so an ambulance job can apply a crutch after check-in / respawn
- **Hospital medic NPC** — spawns at configured medical centers; removes the crutch in exchange for money; auto-validated server-side
- **Framework auto-detect** — works with ESX, qb-core, qbx_core, and ND_Core out of the box; ox_inventory is the preferred inventory
- **React + Tailwind NUI** (prebuilt, ships in `web/dist/`) — medic dialog, EMS menu, patient HUD, admin panel; all monochrome, no backdrop blur, fade transitions
- **Admin tooling** — `/addcrutch`, `/removecrutch`, `/crutchadmin` (all command names configurable)
- **Rate-limited & server-validated** — every player-triggered event is throttled and re-checked server-side (crutch state, money, medic proximity, EMS distance, EMS job)
- **Discord logging** — per-event webhooks (EMS give/remove, hospital NPC removals, export calls, admin actions, broken items) configured purely via server convars, so URLs never touch a config file or reach clients

---

## Dependencies

| Dependency | Required | Notes |
|---|---|---|
| [`ox_lib`](https://github.com/overextended/ox_lib) | yes | callbacks, notifications, command registration, textUI, points |
| Inventory | one of | `ox_inventory` (recommended), `qb-inventory`, ESX's legacy inventory |
| Framework | one of | `qbx_core`, `qb-core`, `es_extended`, `ND_Core` |
| [`ox_target`](https://github.com/overextended/ox_target) | optional | needed for the EMS player target option and for the medic NPC when `Config.Interaction = 'target'` |

---

## Installation

1. Drop the `nexdev_crutchsystem/` folder into your resources tree (e.g. `resources/[assets]/[crutchsystem]/nexdev_crutchsystem`).
2. Add to `server.cfg`:
   ```cfg
   ensure ox_lib
   ensure ox_inventory   # if you use it
   ensure ox_target      # if you want the target option
   ensure nexdev_crutchsystem
   ```
3. Register the `crutch` item in your inventory. A ready-to-paste snippet is in [`install/items.lua`](install/items.lua) (covers ox_inventory, QBCore/Qbox, ESX).
4. Copy `install/crutch.png` into your inventory's image folder:
   - `ox_inventory/web/images/crutch.png`
   - `qb-inventory/html/images/crutch.png`
5. Restart the server (or `ensure nexdev_crutchsystem`).

The NUI ships **prebuilt** in `web/dist/`. You don't need Node/Bun to run the resource. (Rebuild is only necessary if you edit `web/src/*`.)

---

## Commands

All names are configurable via `Config.Commands` in `config/config.lua`. Set any value to `false` or `''` to skip registering that command entirely.

| Default | Restriction | Description |
|---|---|---|
| `/addcrutch <id> [seconds]` | `group.admin` ACE | Force a crutch onto a player. `seconds` defaults to `Config.ForceDuration`. |
| `/removecrutch <id>` | `group.admin` ACE | Clear a player's force lock and unequip immediately. |
| `/crutchadmin` | open | Opens the React admin panel. The server-side `nexdev_crutchsystem:admin:list` callback rejects non-admins. |

---

## Configuration highlights

Open [`config/config.lua`](config/config.lua) for the full annotated config. The most-asked-about settings:

```lua
-- Allowed ambulance job names (any framework — bridge just reads job.name)
Config.AllowedJobs = {
    ['ambulance'] = true, ['ems'] = true, ['doctor'] = true,
    ['ems_chief'] = true, ['medic'] = true, ['paramedic'] = true,
}

-- Auto-force duration when EMS gives a crutch (seconds; 0 = no force lock)
Config.ForceDuration = 10 * 60

-- Fully block fighting while crutched (weapons auto-holster, crutch never
-- drops from combat) and/or block sprinting. Both default to false.
Config.BlockCombat = false
Config.BlockSprint = false

-- Hospital NPC removal pricing
Config.ChargeMoney  = true
Config.RemovalPrice = 2500
Config.MoneyAccount = 'cash' -- or 'bank'

-- Where to spawn medic NPCs and place blips
Config.MedicLocations = {
    {
        name   = 'Pillbox Medical Center',
        coords = vector4(296.27, -591.97, 43.27, 73.70),
        radius = 50.0,
        blip   = { enabled = true, sprite = 61, color = 2, scale = 0.8, label = 'Crutch Doctor' },
    },
}

-- ox_target third-eye OR ox_lib textUI proximity prompt
Config.Interaction = 'target' -- or 'textui'
Config.TextUI = {
    distance = 2.0, label = '[E] Remove Crutch', key = 38,
    icon = 'crutch', position = 'right-center',
}

-- UI master switch + per-flow toggles
Config.UI = {
    Enabled = true, MedicDialog = true, EmsMenu = true,
    PatientHUD = true, AdminPanel = true,
    HUDPosition = 'bottom-left', -- top, right, bottom, left, or any corner
}
```

---

## Discord logging

Webhook URLs are **convars only** — they are never read from any config file. Add them to `server.cfg` with `set` (never `setr`, which would replicate the URL to every client):

```cfg
set nexdev_crutchsystem:webhook:default "https://discord.com/api/webhooks/…"

# optional per-event overrides — each falls back to `default` when unset
set nexdev_crutchsystem:webhook:admin "https://discord.com/api/webhooks/…"
set nexdev_crutchsystem:webhook:item_broken "off"   # silence one event
```

Logging is active for any event that resolves to a URL; with no convars set, nothing is ever sent. Embed appearance (bot name, avatar, per-event colors, identifier lines) stays in [`config/sv_config.lua`](config/sv_config.lua).

| Event key | Fires when |
|---|---|
| `ems_give` | EMS prescribes a crutch to a patient |
| `ems_remove` | EMS removes a patient's crutch |
| `npc_removal` | a player removes their crutch at the hospital NPC (includes price + whether it was a nex or third-party crutch) |
| `force` | another resource calls the `ForceCrutch` / `RemoveCrutch` exports (ambulance job integrations) |
| `admin` | `/addcrutch`, `/removecrutch`, or an admin panel removal (includes the admin's identity) |
| `item_broken` | a crutch item is consumed after its configured number of uses |

Every event falls back to the `default` webhook when it has no convar of its own; set an event's convar to `"off"` to silence it entirely. Entries include the players' names, server IDs, and (optionally) license/discord identifiers.

---

## Exports

All exports are server-side unless noted. Resource name is `nexdev_crutchsystem`.

| Export | Returns | Use case |
|---|---|---|
| `ForceCrutch(target, durationSeconds?, label?)` | `boolean` | Force-equip a crutch on a player. Used by ambulance jobs after check-in/respawn. `label` is shown in the admin panel (default `'EMS'`). |
| `ClearForce(target)` | `boolean` | Removes the force lock without unequipping. |
| `RemoveCrutch(target)` | `boolean` | Clears the force lock AND unequips the prop. |
| `ListForced()` | `table[]` | Snapshot of every currently-forced player: `{ id, name, secondsLeft, sourceLabel }`. |
| `IsPlayerCrutched(src)` | `boolean` | Is this player currently using a crutch (item-use or force). |
| `PlayerHasCrutch(src)` | `boolean` | Alias of `IsPlayerCrutched`. |
| `PlayerNearMedic(src)` | `boolean` | Is the player within any `Config.MedicLocations` radius. |
| `useCrutch(source, item, slot, data)` | — | ox_inventory `server.export` target for the `crutch` item. Don't call directly. |

**Client-side exports** (resource `nexdev_crutchsystem`):

| Export | Returns |
|---|---|
| `SetWalkStyle(walk)` | sets the clip-set to restore after unequip |
| `IsUsingCrutch()` | `boolean` |
| `IsForced()` | `boolean` |

### Example: ambulance job auto-force after revive

```lua
-- in your ambulancejob server script, after a successful revive:
exports.nexdev_crutchsystem:ForceCrutch(playerId, 600, 'EMS')
```

### Example: read crutched state from another resource

```lua
if exports.nexdev_crutchsystem:IsPlayerCrutched(source) then
    -- e.g. block running, disable sprint sound, etc.
end
```

---

## Net events

Only the events you'd reasonably trigger from another resource are listed.

**Server → client** (trigger from server):

| Event | Args | Equivalent export |
|---|---|---|
| `nexdev_crutchsystem:client:crutch` | — | toggle from inventory use |
| `nexdev_crutchsystem:client:forceCrutch` | `duration?` | `ForceCrutch` |
| `nexdev_crutchsystem:client:clearForce` | — | `ClearForce` |
| `nexdev_crutchsystem:client:forceRemove` | — | `RemoveCrutch` |

Prefer exports over events when calling from another resource — exports also update the server's `equipped[]` / `forcedPlayers[]` tracking.

---

## How removal at the medic NPC works

```
player walks into MedicLocation radius
  → NPC spawns + blip shows
  → ox_target or textUI prompt appears (gated by "have crutch" check:
    nex crutch OR a detectable third-party one, e.g. wasabi_crutch IsCrutchActive)
  → click / press E
    → React medic dialog opens (or ox_lib progressBar if UI disabled)
    → "Pay $X" / "Remove Crutch"
      → server `canAfford`        validates: price + has-crutch* + near-medic + has-money
      → NPC plays the animation
      → React drives the visible progress bar (RAF) for Config.Animation.duration
      → server `chargeMoney`      validates again + charges
      → server `selfRemoveInternal` clears the internal crutch (if any)
      → third-party hooks fire (wasabi_crutch, ak47_crutch — if running)
```

\* has-crutch = the server's own tracked state, OR a client claim of an external
crutch that is only honored when a `Config.CrutchResources` entry with an
`isActiveExport` is actually running on the server.

Every server callback is rate-limited and re-checks the player's state. Spoofing the NUI events on the client can't bypass any of the gates — the worst a spoofed external-crutch claim can do is charge the spoofer for a removal they didn't need.

---

## Compatibility notes

- **Any ambulance resource** — the bridge only reads `playerData.job.name`, so as long as your ambulance job sets a name listed in `Config.AllowedJobs`, EMS interactions work. No hardcoding to a specific ambulance script.
- **Third-party crutch resources** — the hospital NPC and the EMS "Remove Crutch" option also fire removal hooks for `wasabi_crutch`, `ak47_crutch`, and `ak47_qb_crutch` (see `Config.CrutchResources`). Lets you run this alongside another crutch script during a migration. Empty the table if you don't want this.
- **wasabi_crutch** — full interop: because wasabi exposes an `IsCrutchActive` client export (declared via `isActiveExport` in `Config.CrutchResources`), the hospital NPC option appears — and removal works, including payment — even for a player who *only* has a wasabi crutch, not a nex one. Other crutch resources can plug into the same flow by adding their own `isActiveExport`; entries without one are still cleared on removal, they just can't make the NPC option appear on their own.
- **Inventory** — ox_inventory is preferred (cleanest integration). For QB / ESX inventories use the `CreateUseableItem` / `RegisterUsableItem` snippets in `install/items.lua`.

---

## License

Use it. Fork it. Don't resell it as-is.
