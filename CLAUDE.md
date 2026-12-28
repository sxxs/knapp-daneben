# Knapp daneben

iPhone app (SwiftUI, ARKit). Read `SPIEL.md` (rules, decisions, next steps), `PLAN.md` (structure, rules to keep) and `HANDOFF.md` (build, sign, checklist for the device, pitfalls) before changing anything.

- Code comments and commits in English, all texts of the app in German
- Work goes straight to `main`
- Never commit a team ID (`DEVELOPMENT_TEAM` belongs into `Config/Local.xcconfig`), names (only `LICENSE` and `docs/datenschutz.html` say who is responsible), recorded sessions or pictures. The repository is public, and every push to `main` that touches `docs/` changes the web page
- No network, no tracking, no third-party libraries
- The rules live in `RadarKit/Sources/RadarGame` without any Apple framework and are tested there; `App/` stays thin
- `Game` gets the time and the picture from outside. Everything it says or plays is an `Effect`
- Nothing on the screen or in the sounds may show the pattern while it is rebuilt (also when `proving`), or the moved piece in `Mode.thief` before somebody has touched it
- Version: `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in `Config/Base.xcconfig`, and `SPIEL.md`

Tests: `swift test --package-path RadarKit`. They also build and run on Linux (Swift 6.2, `swift build --build-tests -c release -Xswiftc -enable-testing`); the older compiler there gives up on long arithmetic expressions, so split them. The app itself needs Xcode.
