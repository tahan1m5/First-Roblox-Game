# Darling Kingdom testing

Run these checks from the repository root in Codex Cloud:

```bash
bash scripts/setup.sh
bash scripts/check.sh
python3 -m unittest discover -s tests -p test_publish_private.py
bash scripts/build.sh
```

| Check | What it demonstrates |
| --- | --- |
| StyLua and Selene | Luau formatting and static analysis |
| Luau analyzer, Luau CLI, and Lune | The portable typed test compiles and runs in both interpreters |
| Rojo source map, build, and Lune inspection | The binary place is readable and contains the service mappings, modular folders, and streaming setting |
| Python deployment tests | Private-target checks and publishing logic work against mocked Roblox responses |
| GitHub Actions validation | The hosted runner executes the same checks and uploads a build artifact |

## Device tests for a future private build

- **Phone.** Check launch, safe areas, touch controls, readability, and responsiveness on a representative low-end phone.
- **Tablet.** Check orientation changes, touch reach, UI reflow, and compatibility with a large viewport.
- **PC.** Check mouse, keyboard, resize behavior, and focus.
- **Experience settings.** Confirm phone, tablet, and computer support in Creator Dashboard before scheduling tests. Use the approved private target and test accounts.

Source and build checks run without contacting Roblox. Device testing starts after authorization to publish a private build. [Private deployment guide](private-mobile-playtesting.md)
