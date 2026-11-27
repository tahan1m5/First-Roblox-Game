# Run a Monster Hotel! Game design

## Player experience

Restore an abandoned inn in Monster City, a supernatural district where a guest can float through a keyhole and still complain about the room. The game mixes atmospheric horror and original hospitality comedy. Hotels operate continuously in a shared city. Progress comes from restoring and running your own property at your own pace. There are no timed rounds, competitions, leaderboards, forced themes, or mandatory resets.

The core loop is **clean → repair → decorate → welcome guests → meet needs → receive reviews → earn and expand**. The signature mechanic is that unhappy monster guests can leave a sharply worded, predefined complaint and one limited, species-specific mess or damage incident related to a real unmet need. Free basic cleaning and repairs keep the hotel recoverable.

## City and starter hotel

Monster City has a central Moonwell Plaza, City Arrivals, the Crooked Cabinet furniture shop, Moss & Mortar cleaning and hardware, Second Shift Hiring Agency, and the Bellwether House landmark. A spine and three branching streets reach six equal player plots. These have identical build areas and access from matching cross streets. A full cycle takes 20 real minutes by default. Guest populations may later weight their arrivals by local time.

The future starter hotel has fixed architecture with an entrance, reception, two bedrooms with private bathrooms, storage, and reserved horizontal and vertical expansion space. Its initial conditions visibly include dirt, rubbish, cobwebs, dust, dirty windows, cracks, a damaged bed, broken lights, peeling wallpaper, and damaged plumbing. Each player starts with the same layout and recovery options. Phase 2 delivers the plot pads. Hotel construction begins in Phase 3.

## Restoration and customization

- **Cleaning.** Hold and scrub with touch or mouse. Give rubbish, sweeping, mopping, dusting, wiping, vacuuming, and supernatural messes different tool affinities and visible progress. Free hands and basic tools always cover ordinary recovery. Track room cleanliness independently. Add staged dirt removal, modest particles, timing and animation feedback, and localized sound hooks.
- **Repairs.** Track durability for furniture and room fixtures. Use tool-based holds and update the visual state on completion. Repair damage to lamps, beds, walls, windows, plumbing, furniture, and other items. Support frozen, cursed, water-damaged, or scorched states through the same repair model. Furniture remains owned when damaged.
- **Building mode.** Provide a separate angled construction camera, a grid ghost, rotation, move, purchase, sell, recolor, and wall/floor/light finishes. Give the catalog price, theme, and category filters, plus a supported last-edit undo where ownership and cost reconciliation permit it. Approve placement only if it stays on the owned floor, does not overlap, and preserves entrances and routes to essentials. Walking uses normal Roblox controls.
- **Themes.** Gothic, modern, luxury, pastel, fantasy, cyberpunk, tropical, and horror are appearance choices. Functional tags provide the same accommodation options across themes. Offer the catalog through both physical shops and quick access.

## Guests, needs, and incidents

Guests arrive, walk to reception, show their room requirements, wait for assignment, walk to a room, use facilities and request services, then check out, pay, leave a review, and depart. Players assign them manually until they recruit a receptionist. Every guest profile carries species, personality, budget, requirements, comfort and service needs, patience, satisfaction, stay duration, and potential tip.

| Species | Initial behavior and accommodation | Incident after a relevant unmet need |
| --- | --- | --- |
| Human | Looks for a clean bed and working bathroom | Extra rubbish or ordinary wear |
| Vampire | Needs darkness and a place to sleep at odd hours | Too much light can cause a broken lamp after a warning |
| Ghost | Values a clear, calm room with a suitable anchor decoration | May displace or unsettle a decoration using a repairable state |

Species are configuration-driven. Later species can include werewolves (scratches), zombies (slime), witches (curses), skeletons, yetis (frozen pipes), dragons (scorching), aliens (electronics disruption), mermaids (leaks), and ogres. Keep incident eligibility tied to unmet needs, cap damage per stay, and avoid chain reactions. The owner receives an understandable warning before a severe outcome.

| Satisfaction factor | Initial weight |
| --- | ---: |
| Cleanliness | 30% |
| Species requirements | 30% |
| Comfort | 20% |
| Service | 10% |
| Value for money | 10% |

Explain the biggest actual factors in each predefined review. Five stars gives normal payment, a generous tip, and reputation improvement. Four stars pays normally and improves reputation. Three stars pays normally and creates routine turnover cleaning. Two stars creates extra mess and reduces reputation. One star can cause one severe species-specific but repairable incident. Keep a recent, bounded window for room ratings and hotel reputation so the owner can recover.

## Economy and growth

Monster Cash (M$) is earned from bookings, tips, services, tasks, and milestones. Spending covers furniture, tools, upgrades, expansions, and wages. Offer adjustable room rates with suggested prices.

| Starting economy | M$ |
| --- | ---: |
| Starting balance | 500 |
| Basic tools and manual repairs | 0 |
| Typical standard booking | 80–150 |
| Standard bed | 150 |
| Blackout curtains | 75 |
| Basic decor | 25–100 |
| Improved cleaning tool | 300 |
| Housekeeper recruitment | 1,000 |
| Additional bedroom | 2,000 |
| Restaurant expansion | 10,000 |
| Additional floor | 20,000 |

Stages are Rundown Inn → Boutique Hotel → Grand Hotel → Luxury Resort → Monster Empire. Track cash, Hotelier XP/level, recent reputation, room ratings, achievements, species discoveries, and permanent unlocks. Use money, level, and reputation for major room/floor, lounge, restaurant, spa, pool, and specialized accommodation unlocks. Prices and numbers are configurable starting values for playtesting.

## Staff and visitors

Housekeepers clean vacant rooms, receptionists match available rooms to guest requirements, and maintenance workers repair damage. Chefs, security, and managers can follow once the underlying services exist. Recruitment price, wages, and upgradable efficiency make staffing a decision. After qualifying staff are hired, offline earnings use an estimated operating profit at about 25%, capped at eight hours and a configured cash limit. Offline progression generates no NPC simulation, losses, unpaid wages, or incidents.

Players may visit and explore other hotels. Later support verified bookings, predefined visitor reviews tracked separately from NPC ratings, and owner-permitted help with cleaning or repairs. Visitors never gain authority to move, sell, delete, damage, or recolor another player's property. Visitor ratings have no destructive effects.

## Interface and premium products

Maintain a vintage hotel ledger aesthetic even when a hotel uses another decoration theme. The future HUD shows cash, reputation, local time, requests, tools, Build, Guest Ledger, and catalog. The Ledger holds room conditions, bookings, requirements, requests, reviews, staff, finances, and hotel statistics. Use readable complaint stamps and restrained reward effects. Include settings for reduced flashing, reduced motion/shake, and separate ambient volume.

Planned monetization may include VIP, premium furniture, building packs, tool cosmetics, employee outfits, sign and decorative effects, saved design slots, convenience, and direct Monster Cash purchases. Keep premium perks optional and all species compatible with earned amenities. Paid random rewards, damage-triggered offers, and forced purchases are outside the design. Real products and receipt handling require explicit approval and idempotent processing before activation.

See the [roadmap](DEVELOPMENT_ROADMAP.md), [art direction](ART_DIRECTION.md), and [data model](DATA_SCHEMA.md) for implementation boundaries.
