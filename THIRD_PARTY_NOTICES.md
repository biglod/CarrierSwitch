# Third-party notices

CarrierSwitch's file-access layer is a subset of **WQ Files** (also called Worse Query Files) by kolbicz, used under GPL-3.0-or-later.

- Project: <https://github.com/kolbicz/WQFiles>
- Version used: 0.9.75, commit `a5fb9c70839e4774e9614929529cb3bad83ba60e` (2026-12-19)
- Copyright/credit: WQ Files and its contributors; see the upstream README for the full credits.
- License: GNU General Public License v3.0 or later — full text is in [`LICENSE`](LICENSE) and [`Vendor/WQAccess/LICENSE`](Vendor/WQAccess/LICENSE).
- Copied files (unmodified): `WQAccess.h/m`, `WQAccessSafety.h`, `WQCore.h/m`, `WQHotdog.h/m`, `WQLocalization.h/m`, `WQScanJournal.h`, `WQLaunchServices.h/m`.

The copied layer itself credits these upstream sandbox-access projects, both GPL-3.0-or-later:

- **hotd0g** by Simon Münch (lostfnm): <https://github.com/lostfnm/hotd0g>. The Siri Shortcuts XPC / PhotosFileProvider / LocalStorage bookmark technique used by `WQHotdog.m`.
- **worse_query** by Taj C (forcequit): <https://github.com/forcequitOS/worse_query>. The App Group token technique and its cache layout, used by `WQAccess.m`.

CarrierSwitch's own additions are the filesystem engine (`CarrierSwitch/Engine/`), SwiftUI app, tests, icon, and build scripts. They are also released under GPL-3.0-or-later.

Apple, iPhone, iOS, CMHK and China Mobile names are trademarks of their respective owners. This project is not affiliated with or endorsed by any of them.
