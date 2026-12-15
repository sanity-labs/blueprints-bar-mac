# Agent Guidelines for BlueprintsBar

## Project Overview

BlueprintsBar is a native macOS menubar app for browsing Sanity Blueprints API data. It is **read-only** — no POST, PUT, or DELETE operations. The app reads auth tokens from the local Sanity CLI config at `~/.config/sanity/config.json` (`~/.config/sanity-staging/config.json` for staging). A `SANITY_AUTH_TOKEN` environment variable overrides both. Without a token, the scope picker shows "Not Logged In".

## Architecture

Pure SwiftUI. Latest stable macOS only (macOS 27): the deployment target, local Xcode, and the CI runner image move together to each new release, so the code has no availability checks. Swift 6 language mode with `MainActor` default isolation and approachable concurrency. The app uses two scenes:

- `MenuBarExtra` with `.window` style — the primary popover UI
- `Window` scene — a detachable standalone window opened via menu action

Both scenes render the same `ContentView` and share a single `AppState` (via `@Observable` + `.environment()`). Navigation is a manual stack (`AppState.path: [Route]`), not `NavigationStack`. This keeps both scenes in sync without framework-level navigation conflicts.

The API client (`BlueprintsClient`) is an immutable `nonisolated` `Sendable` struct. It holds the environment and the scope, and it calls the Blueprints, Functions, and Management APIs. Changing environment or scope creates a new client. `AppState` derives `environment` and `scope` from the client, so they cannot disagree. The last environment is saved in `UserDefaults` (`environment` key).

Model types are `nonisolated` so that decoding does not need the main actor.

### Data loading pattern

All API data is loaded lazily with `.task {}` on the view that needs it. `Loader` (in `Views/Components.swift`) wraps one load: spinner, content, or a `ContentUnavailableView` with Retry. Each tab in the stack detail view is its own `Loader`, so it fetches when selected and again on every visit. The selected tab is `AppState.stackTab`, so it survives navigation back from a resource or operation; `AppState.openStack` resets it. The stack read endpoint updates the header (name, recent operation with kind, resource count) without blocking the tabs; the header shows the list data until then.

`OperationDetailView` loads the single operation (for messages and `actor`) and the logs together. The logs do not wait for the operation, and a failed operation refresh keeps the list-derived data. The Reload button runs both again.

`ResourceDetailView` shows the list data as is: the resource read endpoint adds nothing and has returned 404 for valid IDs. It loads the resource's last operation with `operationId`.

The stack list is sorted client-side by `recentOperation?.createdAt ?? createdAt`, descending. The API doesn't guarantee ordering by recent activity.

Models are `Decodable` only and decode only the fields the views use. Arbitrary JSON (`parameters`, `providerMetadata`) decodes into `JSONValue`.

## Key Constraints

**Minimal code footprint.** Prefer SwiftUI built-ins over custom styling. Let the framework handle materials, spacing, and colors. Every custom modifier is a maintenance burden — only add them when the default is clearly wrong.

**Don't fight the framework.** We tried intercepting `MenuBarExtra` clicks with custom `NSStatusItem`/`NSPopover` — it worked but doubled the code and lost all system styling. We also tried `NSEvent` monitors for right-click context menus on the menubar icon — not possible in pure SwiftUI, so we kept the existing menu structure. Concessions that simplify code are better than clever hacks.

**SwiftUI only.** Avoid AppKit except where SwiftUI has no reasonable alternative. Current exceptions: `NSApplication.shared.activate()` (required for LSUIElement apps), `NSApplication.shared.terminate()`, and `NSPasteboard.general` (no SwiftUI clipboard API on macOS). If a feature requires deeper AppKit integration, reconsider whether it's needed.

**LSUIElement app.** No dock icon. The menubar icon is the only entry point. `NSApplication.shared.activate()` is required when opening the detached window — LSUIElement apps don't activate automatically.

**No App Sandbox.** The app reads `~/.config/sanity/` which requires filesystem access outside the sandbox. This is a developer tool, not an App Store app.

**Swift 6 strict concurrency.** All model types are `Sendable`, with no `@unchecked`. CI builds in Release mode, which can catch concurrency errors that Debug misses. Build Release before you push.

**Colorblind-friendly status indicators.** Shape encodes state and color reinforces it: blue `●` completed, orange `■` failed, cyan `◆` in progress, gray `◆` queued, gray `○` unknown. The other Blueprints viewers use the same shapes. Never rely on color alone.

**Fixed timestamp format.** Use `yyyy-MM-dd HH:mm` (or `HH:mm:ss` for logs), not locale-dependent formatting.

## API Details

Blueprints endpoints are under `/vX/blueprints` with headers:
- `Authorization: Bearer <token>`
- `x-sanity-scope-type: organization|project`
- `x-sanity-scope-id: <id>`

Management API (orgs, projects) uses `/v2021-06-07/` prefix, no scope headers.

The app supports multiple API environments. Additional environments are only shown when their corresponding CLI config directory exists on disk.

`Operation.title` is the row title: `userMessage`, then the first non-empty line of `systemMessage`. Rows without either show "No message" with `.tertiary` styling.

`Operation.kind` is `create`, `deploy`, `pre_deploy`, `destroy`, `promote`, or `unknown`; `unknown` and missing values are not shown. `Operation.actor` is the identity and permission that authorized the operation (`userId`, `projectUserId`, `tokenType`, `tokenScope`, `permission`). The API returns it from the operation endpoints but does not document it in OpenAPI yet; older operations have `null`.

`Resource` exposes `resolvedParameters` (parameters with templates expanded). Rendered in `ResourceDetailView` as a collapsed `DisclosureGroup`, only when non-nil and non-empty.

The operations list filter `resourceId` returns at most one operation: the one that last wrote the resource (`resources.operation_id`). For grouped resources (compound IDs such as `RS-FN-xxx:yyy`) it returns none. So the app reads `Resource.operationId` directly.

The app does not use the log stream (SSE) endpoint, which may be retired, or the resource search and discover endpoints.

## Display conventions

Many list rows and metadata blocks render small `·`-separated runs of text. To keep the eye trained, follow this order.

**Caption line, left to right:**

1. `id` (monospaced)
2. counts (e.g. "5 resources")
3. kind / type (operation kind, or resource type without the `sanity.` prefix)
4. timestamp (the row's primary event time)
5. secondary refs (parent IDs, etc.)

Captions don't use label prefixes. Fields are positional only. Use `Caption`.

`blueprintId` is intentionally omitted from list-row captions and the stack header — users rarely need it for navigation. It shows in the operation detail metadata, the only place where it is actionable context.

**Right column of list rows, left to right:**

1. duration (`Xs`) — only when paired with a known completion
2. status indicator (shape via `StatusIndicator`)
3. status text (uppercase caption, when meaningful)

`OperationStatusView` renders items 1 to 3.
4. chevron (when navigable)

**Header metadata** (e.g. `StackDetailView.header`) is freer than list rows but groups into clusters: identity (`id · count`) first, then the recent-operation cluster (`statusIndicator opId · kind · createdAt · Xs`). Duration stays inside the operation cluster since the header has no list-row right column.

**Detail views** (single-resource, single-operation) are a plain `List` with sections. Labeled values go in a `MetadataGrid`, which skips nil values, like the admin inspector. The caption-line convention applies only to list rows and the stack header.

**Log rows** use `.system(.caption, design: .monospaced)` for the message body. The timestamp/level header is `.caption2` monospaced. Stack logs are newest first with the date; operation logs are oldest first with `HH:mm:ss`, like the admin execution log. Logs render inside a `List` with `.listStyle(.plain)`; do not replace this with a `ScrollView`.

## Build and Release

Build locally:
```
xcodebuild -project BlueprintsBar.xcodeproj -scheme BlueprintsBar -configuration Debug build
```

Always verify Release builds before pushing — stricter Swift concurrency:
```
xcodebuild -project BlueprintsBar.xcodeproj -scheme BlueprintsBar -configuration Release -derivedDataPath build build
```

Release: tag `main` (`git tag -a vX.Y.Z -m "BlueprintsBar X.Y.Z"`) and push the tag. `.github/workflows/release.yml` runs on `v*` tags only. It builds Release on the GitHub-hosted `xcode-27` image, sets `MARKETING_VERSION` from the tag, zips the app, and creates a GitHub Release with generated notes. A pushed tag is the only place a version is declared; `MARKETING_VERSION` in the project stays `1.0`.

The build is arm64 only and ad-hoc signed, not notarized: users clear quarantine with `xattr -cr` or System Settings. The deployment target and the runner image move together to each new macOS release; the README install section names the last release for older macOS.

The project uses a folder-synchronized group (`PBXFileSystemSynchronizedRootGroup`), so new files under `BlueprintsBar/` join the target without project file edits. Info.plist keys come from `INFOPLIST_KEY_*` build settings.

### Testing against staging

The app starts on the last environment it used. To test on staging without calls to production, set it before launch:

```
defaults write io.sanity.BlueprintsBar environment staging
```

Delete the key afterward (`defaults delete io.sanity.BlueprintsBar environment`).

## Style Preferences

- Lean on SwiftUI defaults for spacing, colors, and materials
- Use semantic styles (`.secondary`, `.tertiary`, `.quaternary`) not custom colors
- Keep views flat and declarative — avoid deep nesting or coordinator patterns
- Load data with `.task {}` (or `Loader`), not `onAppear` + Task
- Error and empty states use `ContentUnavailableView`, or one inline caption inside a detail list
- Prefer computed properties over helper methods when no parameters needed
- Don't make extra API calls that aren't justified — each endpoint fetch should serve a clear purpose
- Always ask the user before git operations (commit, push, tag)
