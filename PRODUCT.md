# Product

<!-- impeccable:product-schema 1 -->

## Platform

macos

## Users

The author and a few colleagues, each working on their own Mac, managing storage they or their teams have credentials for: S3-compatible buckets (AWS S3, Cloudflare R2, Hitachi HCP/Vantara, MinIO, generic endpoints) and WebDAV, FTP/FTPS, or SFTP servers. They are technical operators — admins, developers, and support staff — who need to browse, transfer, and clean up remote storage without opening a terminal or a browser tab.

## Product Purpose

S3Sil is a native macOS file browser for object storage and file-transfer protocols. It exists so daily storage tasks — find an object, upload a file, create or empty a bucket, fix an ACL, copy a presigned URL, delete a folder tree — can be done in one native window instead of a stack of CLI tools and web consoles. Success means a colleague can hand the app to another colleague with their own credentials and have the same safe, predictable workflow, with nothing installed beyond the app itself.

## Positioning

One window that speaks both object storage and classic file protocols: S3-compatible endpoints plus WebDAV, FTP/FTPS, and SFTP, implemented natively. SigV4 is written in Swift, there are no third-party dependencies, no web views, and no telemetry. The differentiator a neighboring S3 browser cannot copy without redesign is the protocol-aware capability model: S3-only surfaces (bucket lifecycle, ACL editing, presigned URLs, multipart labels) appear only where the provider can honor them, and are hidden or explained where it cannot.

## Operating Context

- Distributed internally as a locally built `S3Sil.app` via `scripts/make-app.sh`; no App Store, no notarization. Signing is a self-signed "S3Sil Local" identity where available, ad-hoc otherwise.
- Each user runs it on macOS 14 or later, Apple Silicon, signed in with their own credentials. Profiles are metadata only (`~/Library/Application Support/S3Sil/profiles.json`); all secrets live in one consolidated Keychain item per Mac.
- Daily work happens against LAN MinIO (often plain HTTP), cloud S3/R2, HCP/Vantara gateways, and internal WebDAV/FTP/SFTP servers; a trusted local network is the assumed environment for HTTP endpoints.
- Development loop is `swift build` and `swift test`; protocol smoke runs use `scripts/smoke-docker.sh` plus `S3SilSmoke`, and the S3 end-to-end path uses `scripts/smoke-minio.sh` against a local MinIO.

## Capabilities and Constraints

Confirmed functionality: connection profiles with provider presets; bucket create/delete and canned bucket ACL editing where effective; object listing with breadcrumbs and prefix search; upload (single and multipart ≥ 64 MiB, 16 MiB parts, four in flight); download with drag-out to Finder; presigned URLs (15 minutes to 7 days); recursive delete; folder creation; inspector and a transfer queue with per-item cancel/retry and three concurrent transfers; WebDAV, FTP/FTPS, and SFTP browsing with the same transfer workflow.

Technical constraints: native SwiftUI/AppKit, Swift 5.10, macOS 14+, arm64. Not sandboxed; the bundle enables `NSAllowsArbitraryLoads` for LAN HTTP endpoints. FTP/FTPS shells out to `/usr/bin/curl`; SFTP to `/usr/bin/sftp` with an app-owned `known_hosts` (trust on first use). Non-S3 protocols have no bucket concept. MinIO bucket ACLs are read-only (emulated), R2 has none. Presigned URLs, multipart UI, and bucket operations are S3-only. Versioning, object lock, bucket policies, and object ACLs are out of scope. FTP/SFTP upload progress is known only at completion; transfers are polled for progress.

Distribution is internal: no App Store review, no notarization, no auto-update. Users build or receive the bundle and launch it directly.

## Brand Commitments

- Name: S3Sil. Spelling and capitalization are fixed.
- Voice in the app and README: plain, technical, lowercase-precise English; no marketing claims; error messages say what failed and what to check.
- Existing assets: `Resources/AppIcon.icns` (and `Resources/AppIcon-1024.png`).
- License: Apache-2.0. No telemetry, no credential logging, no remote calls other than the storage endpoints the user configured.
- The product must never claim a capability the connected provider does not have.

## Evidence on Hand

- `README.md` — features, provider setup tables, known limitations, security notes.
- `docs/providers.md` — provider defaults, addressing, regions, cited sources.
- `docs/acl-multipart.md`, `docs/listing-behavior.md`, `docs/drag-drop-research.md`, `docs/sigv4-sources.md`, `docs/sigv4-suite/` — behavior references and official SigV4 vectors.
- `Tests/S3SilKitTests/` — 70 passing tests plus a MinIO smoke harness.
- `Resources/AppIcon.icns` — the only brand asset on hand.

No customer testimonials, benchmark numbers, pricing, or usage statistics exist. Future work must not invent them.

## Product Principles

1. Native first: one macOS app using system components, with no web view and no third-party runtime between the user and their storage.
2. Tell the truth about capabilities: show an S3-only feature only where the provider can honor it, and explain a degraded one instead of faking success.
3. Keep secrets local: credentials in the Keychain only, one prompt at most per launch, nothing in logs, arguments, or telemetry.
4. Same workflow, honest differences: browse, upload, download, and delete work the same way on every protocol; protocol-specific gaps are surfaced, not hidden.
5. Fail safely on destructive work: confirm replacement of existing objects, report partially failed deletes instead of claiming success, and never delete outside the folder the user selected.
