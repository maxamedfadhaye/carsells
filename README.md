# AutoHub car marketplace

AutoHub is a Flutter marketplace sample backed by on-device SQLite. It has no
Firebase dependency. SQLite stores accounts, salted password verifiers,
vehicles, vehicle photos, categories, favorites, and purchase requests.
SharedPreferences stores the signed-in user id and appearance preference.

## Run

```shell
flutter pub get
flutter run
```

For Windows desktop, SQLite is initialized with `sqflite_common_ffi` before
the app starts. Android and iOS continue to use the native `sqflite` driver.
For Chrome, the web FFI driver uses SQLite WASM at `web/sqlite3.wasm` and
persists through browser IndexedDB. That browser store is separate from the
native database on a device; the existing native database filename and schema
are unchanged.

To provision an administrator on a fresh install, supply private credentials
at build/run time:

```shell
flutter run --dart-define=AUTOHUB_ADMIN_EMAIL=admin@example.com --dart-define=AUTOHUB_ADMIN_PASSWORD=use-a-unique-long-password
```

Set both values or neither. Without them the app has no administrator login;
the built-in catalog account has a random password and cannot be used to sign
in. Never distribute a build with shared administrator credentials. Provisioning
is applied only when SQLite is first created; clear app data to re-provision.

Create customer and seller accounts from the registration screen. New seller
listings are pending until an administrator activates them. Images are selected
from the device gallery; the seeded catalog uses remote vehicle photos and
displays a built-in fallback when a photo cannot load.

## Included features

- Role-aware customer, seller, and administrator navigation.
- SQLite persistence and session restoration, with salted PBKDF2-HMAC-SHA256
  password verifiers.
- Search, categories, brand/year/price filters, sorting, favorites, vehicle
  details, and seller contact.
- Seller-owned listing CRUD and administrator listing/user/request management.
- Purchase requests reserve available inventory; requests can be approved or
  declined from the admin view.
- Gallery photo selection, account profile editing, password change, and
  persisted light/dark appearance.

## Validation

```shell
flutter analyze
flutter test
```

SQLite persistence and gallery picking require a supported native platform.
The app's authentication and role checks are local to the device; this
offline-first sample is not a substitute for server-side authorization in a
multi-user production marketplace. Never use shared administrator credentials.
