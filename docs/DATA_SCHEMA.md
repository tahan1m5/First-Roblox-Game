# Player data design

Phase 2 keeps plot assignments in server memory. Joining a new server may assign a different plot number. No player profiles are written yet. The planned profile stores the hotel in plot-local coordinates so it can be reconstructed on any equivalent site.

## Planned profile v1

Store one record per UserId under a server-controlled key such as `player:<userId>`, with separate test and production data-store names. Use DataStore-friendly strings, booleans, finite integer numbers, and bounded tables. Store catalog/room IDs and grid transforms. Avoid serializing engine instances, remote-supplied values, or free-form review text.

| Field | Contents and invariants |
| --- | --- |
| `schemaVersion`, `revision` | Explicit migration version and monotonically increasing committed revision |
| `cash`, `xp` | Non-negative integers, starting at M$500 and 0 XP. Derive level and stage from progression config. |
| `reputation`, `rooms` | Bounded recent NPC review codes, weighted rating inputs, stable room IDs with cleanliness, condition flags and active facilities |
| `expansions` | Owned layout, floors, rooms and specialist facility IDs |
| `furniture` | Unique item IDs, catalog variant, placement by room/grid/rotation, finish IDs, durability and bounded damage flags. Unplaced items remain owned. |
| `employees` | Role IDs, recruitment and upgrade state, recurring wage schedule references tied to online operation |
| `unlocks` | Furniture, staff roles, expansion eligibility, earned achievements and monster discoveries |
| `settings` | Ambient volume, motion/flashing preferences and supported UI options |
| `offline` | Last eligible server timestamp and claim watermark, stored with balance in the same transaction |
| `session` | Lease owner token and expiry managed by profile storage. Never expose lease credentials to clients. |

Plot IDs, instantiated world models, live guest paths, session queues, and temporary placement previews stay transient. Visitor reviews use verified stay IDs and a bounded separate record. Product receipts require a separately reviewed receipt policy before monetization launches.

## Storage and recovery contract

1. **Load and claim.** Use `UpdateAsync` with a unique session token. Create defaults only on a successful read that confirms no saved record. Migrate in order and validate bounds while claiming the lease. A live incompatible lease, unsupported newer schema, or exhausted DataStore retries prevents mutable play. Preserve the existing record.
2. **Mutate through services.** Apply debits, credits, property, and unlock changes in one server-owned profile. Keep serializable snapshots and a dirty revision. Reuse unique operation IDs where retries can otherwise apply a purchase or reward twice.
3. **Autosave.** Stagger writes, respect budgets, retry transient errors with bounded backoff, and compare lease ownership inside each update. A failed save remains dirty. A late write cannot overwrite a newer active session.
4. **Depart and shut down.** Save on player departure and flush bounded outstanding writes on `BindToClose`. Release the lease in the same successful final update where possible. Lease expiry provides recovery after crashes. Never fall back to writing defaults after a load failure.
5. **Offline earnings.** Use server time, with elapsed seconds clamped to eight hours by default. Eligible staff and a saved estimate qualify the owner for 25% of projected profit, subject to a cash cap. Commit the cash increment and claim watermark together in the lease-checked update. Duplicate joins or retries cannot grant the interval twice. Generate no offline incidents, unpaid wages, or rating losses.

Exercise storage failures with injected service doubles and a separate private test namespace before real profile rollout. See the [architecture](TECHNICAL_ARCHITECTURE.md) and [verification plan](TESTING.md).
