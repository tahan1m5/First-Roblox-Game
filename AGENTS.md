# Darling Kingdom project instructions

- Work cloud-first. The developer has a slow laptop with 4 GB RAM. Run editing, installs, checks and builds in Codex Cloud whenever possible.
- Keep the development toolchain off the laptop. Deploy to a private test experience from GitHub Actions and use the Roblox mobile app for engine playtesting. Keep public access disabled.
- Never use Blender. The production Market Square uses reusable Roblox-native geometry, Terrain, and materials with no external asset preparation. Follow the concept and palette in `docs/art/`. Keep the staged asset library and import checkpoints for optional future evaluation; do not make it a build or deployment dependency.
- Design features for phones, tablets, and PCs. Optimize for low-end devices. Prioritize performance when designing VFX.
- Use modular, maintainable Luau and prefer types where practical.
- Keep the server authoritative and validate client requests on the server.
- Manage memory and clean up unused instances, connections and scheduled work.
- Avoid unnecessary dependencies. Never introduce paid services without permission.
- Explain important technical decisions in beginner-friendly language.
- Run the available tests before completing tasks and keep documentation up to date.
- Only claim Roblox Studio playtesting when it actually occurred.
- Implement new game features only when explicitly requested. Darling Kingdom is a historical romantic dark fantasy RPG. The current scope covers the Phase 1A/1B island and the native Market Square showcase. Detailed buildings, interiors, gameplay, and UI require separate approval.
