# SQLite assets for Flutter web

Downloaded without modification from the official
[Drift 2.35.1 release](https://github.com/simolus3/drift/releases/tag/drift-2.35.1),
matching `pubspec.lock`. Both files must be bundled with the app so database startup
does not require a third-party CDN.

| File | SHA-256 |
| --- | --- |
| `drift_worker.js` | `fe5f13be0526f78293796aefb9a29d3823a2dbdbf1bccd3f0faeb90eaaafd72a` |
| `sqlite3.wasm` | `fbcd2e8214f9231ea961e1b7706a22dd1194cfbfe6f26f13841b5aa7a0be1a1f` |

Direct sources:

- https://github.com/simolus3/drift/releases/download/drift-2.35.1/drift_worker.js
- https://github.com/simolus3/drift/releases/download/drift-2.35.1/sqlite3.wasm

The Drift MIT notice is included as `drift.LICENSE`. SQLite is public domain. See the
[Drift licence](https://github.com/simolus3/drift/blob/drift-2.35.1/LICENSE) and
[SQLite copyright statement](https://sqlite.org/copyright.html).

When upgrading Drift, update both files from the matching official release and
repeat the web persistence check. Serve `.wasm` with `application/wasm`.
Cross-origin isolation headers are optional for the supported IndexedDB fallback;
see the [official web setup](https://drift.simonbinder.eu/platforms/web/).
