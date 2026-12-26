# Vendored SQLite — status and how to update it

`Sources/CSQLite/sqlite3.c` and `include/sqlite3.h` are the public-domain SQLite
amalgamation, vendored so the Linux core and the iOS app compile against the same
SQLite.

| | |
|---|---|
| **Version in the tree** | 3.55.0 (`SQLITE_SOURCE_ID 2026-12-07 14:18:39 c63252be05c68d554991a6c822b67595ea358916c16f2c27d1c611000e56a985`) |
| **Came from** | `sqlite-amalgamation-3550000.zip`, SHA3-256 `d1ae05ff834bde94ce8d795034d3727ea12fae09711b96703539ba580b824214` |
| **Upgrade status** | **Done 2026-12-23** (`SECURITY_PRIVACY_AUDIT.md` P1-2 and S-05; `AUDIT-2026-11-23.md` A-02). Was 3.45.1. |
| **Compile options** | `Package.swift`, target `CSQLite`. FTS5 was removed and `SQLITE_OMIT_LOAD_EXTENSION` added (S-01/S-04/S-05). |

## Why this matters

A restored backup is a SQLite file the app did not write. SQLite parses it, so its
own memory-safety fixes matter more here than in an app that only opens files it
created. Restore also refuses any schema the migrations do not define
(`BackupBundle.swift`, `schemaObjects(of:)`), which narrows what a hostile file can
make SQLite do, but does not replace staying current.

## Updating (do this on a machine that can reach sqlite.org)

1. Pick the current release from <https://www.sqlite.org/download.html> and download
   the **amalgamation** zip (`sqlite-amalgamation-<NNNNNNN>.zip`).
2. **Verify it.** The download page lists a SHA3-256 for each file. Check it:

   ```
   openssl dgst -sha3-256 sqlite-amalgamation-<NNNNNNN>.zip
   ```

   The `openssl` that ships with macOS has no SHA3. There, use:

   ```
   python3 -c "import hashlib,sys; print(hashlib.sha3_256(open(sys.argv[1],'rb').read()).hexdigest())" sqlite-amalgamation-<NNNNNNN>.zip
   ```

   The two values must match exactly. Do not skip this: it is the only evidence that the
   copy is the upstream one.
3. Replace `Sources/CSQLite/sqlite3.c`, `include/sqlite3.h` and `include/sqlite3ext.h`
   with the three files from the zip, unmodified.
4. Update the version, source id, hash and date in the table above, the SQLite section of
   `README.md`, `SBOM.cdx.json`, and `SQLiteBuildTests`, which pins the version, source id
   and compile options.
5. `swift build && swift test`, then the Xcode build and UI suite (CI does both).
   Pay attention to `MigrationFixtureTests`, `BackupBundleTests` and
   `RestoreSchemaTrustTests`.
6. Commit the three files and this document together, so the hash and the files cannot
   drift apart.

## What was checked on the copy in the tree (2026-12-23)

- The zip's SHA3-256 matches the value on sqlite.org's download page, and `sqlite3.c`,
  `sqlite3.h` and `sqlite3ext.h` are byte-identical to the files in it.
- `SQLiteBuildTests` reads the version, source id and compile options from the built library.
- No `socket`, `connect`, `getaddrinfo`, `popen`, `exec*` or `curl_` calls in `sqlite3.c`.
- `dlopen` is called once, in the stock unix VFS extension loader, which
  `SQLITE_OMIT_LOAD_EXTENSION` now compiles out.
