# Barcode Store

BIM493 - Mobile Programming I, Assignment 4, 2026-2027.

A Flutter application for looking up the products of a store by barcode number. The name, price and stock of each product are shown in a clean grid, and products can be searched, added, edited and deleted. All data is stored on the device in a SQLite database, so it is still there after the app is closed.

## Team

- **Tarık Ata Kılıç** - 40312440132
- **Ata Turan** - 22652290356

## Toolchain

Developed with **Flutter 3.50.4 on the Stable channel** (Dart 3.14.4). The project needs **Flutter 3.47 or newer**; the exact package versions are locked in `pubspec.lock`. The SDK itself is not included in the source archive.

| Package | Used for |
| --- | --- |
| `sqflite`, `path` | Local SQLite database |
| `provider` | State management |
| `sqflite_common_ffi` (dev only) | Running the database tests on a computer |

## Setup and run

Install Flutter and add its `bin` directory to PATH. For Android, install Android Studio with its Android SDK and start an emulator or connect a device with USB debugging enabled. Then run these commands from the project root (the folder containing `pubspec.yaml`):

```sh
flutter pub get
flutter devices
flutter run
```

The project targets Android and iOS; it was tested on an Android emulator. The app needs no account and no internet connection.

The product list is empty on the first start. Press **Add Product** to create the first product, or search for a barcode and answer **Yes** when the app offers to add it.

### Tests

```sh
flutter analyze
flutter test
```

There are 30 tests: 6 for the validation rules and the price calculation, 8 for the database (including duplicate barcodes, null stock, negative stock and reopening the database file) and 16 for the user flows and the layout on five screen sizes. The database and user flow tests use a real SQLite database, so they need no emulator.

## Screenshots

| Main screen | Search result | Barcode not found |
| --- | --- | --- |
| <img src="screenshots/main.png" width="240" alt="Main screen"> | <img src="screenshots/search.png" width="240" alt="Search result"> | <img src="screenshots/not_found.png" width="240" alt="Barcode not found"> |

| Validation | Edit product | Delete confirmation |
| --- | --- | --- |
| <img src="screenshots/validation.png" width="240" alt="Validation"> | <img src="screenshots/edit.png" width="240" alt="Edit product"> | <img src="screenshots/delete.png" width="240" alt="Delete confirmation"> |

Tablet in landscape mode:

![Tablet in landscape mode](screenshots/tablet_landscape.png)

## Features

- **Search:** the barcode is queried in the database. If it exists, only that product is shown, highlighted, and **Show all** returns to the full list. If it does not exist, a dialog asks "Product not found. Would you like to add a new product?" and **Yes** opens the form with the barcode already filled in.
- **Add and Edit:** both use the same form with **Save** and **Cancel** buttons. The barcode is the primary key, so it cannot be changed while editing.
- **Price:** it is not typed by the user. It is calculated from the unit price and the tax rate while the form is being filled in.
- **Stock:** it is optional. A product without stock information shows "Not specified", and a stock of 0 shows "Out of stock".
- **Delete:** always asks for confirmation.
- **Validation:** duplicate barcodes, empty fields, negative stock, a unit price of 0 or less and a tax rate outside 0-100 are rejected with a message under the field.
- **Messages:** a short message confirms every added, updated or deleted product, and an error message is shown if a database operation fails.
- **Responsive layout:** one card per row on phones, two cards per row from 600 px and a table from 840 px.

## Assignment requirements

| Step | Requirement | Implementation |
| --- | --- | --- |
| 1 | New project with the latest stable Flutter | Created with Flutter 3.50.4 (stable). |
| 2 | Required packages | `sqflite`, `path` and `provider` in `pubspec.yaml`. |
| 3 | Data model and data access layer | `Product` (`lib/models/product.dart`), `DatabaseHelper` and `ProductDao` (`lib/data/`). |
| 4 | Main screen | `MainScreen`: barcode field and **Search** button at the top, product grid below (`ListView` + `Card` on phones, `DataTable` on wide screens), **Edit** and **Delete** buttons for each product. |
| 5 | Search function | `ProductDao.findByBarcode()` queries the database. A found product is highlighted and shown alone; otherwise the "Product not found" dialog opens. |
| 6 | Product add form | `ProductFormScreen` with a field for every column and **Save** and **Cancel** buttons. |
| 7 | Edit and delete | **Edit** opens the same form with the existing values; **Delete** opens a confirmation dialog. |
| 8 | Persistent data | Stored in a SQLite file with `sqflite`. |
| 9 | UI refresh and responsive layout | `ProductProvider` reads the list again after every CRUD operation and notifies the UI. The layout changes at 600 px and 840 px. |
| 10 | Testing | `test/` covers duplicate barcodes, empty fields, negative stock and every user flow. |

The three required UI elements are the main screen, the **Add Product** screen and the **Edit Product** screen.

## Database

There is one table, `ProductTable`:

| Column | Type | Rule |
| --- | --- | --- |
| BarcodeNo | TEXT | Primary key |
| ProductName | TEXT | Not null |
| Category | TEXT | Not null |
| UnitPrice | REAL | Not null |
| TaxRate | INTEGER | Not null |
| Price | REAL | Not null |
| StockInfo | INTEGER | Can be null, cannot be negative |

`Price` is `UnitPrice + UnitPrice × TaxRate / 100`, rounded to 2 decimals. The barcode is stored as text, so leading zeros are kept.

## Source organization

| File | Role |
| --- | --- |
| `lib/main.dart` | Starts the app and sets up the theme and the provider. |
| `lib/models/product.dart` | `Product` model, price calculation and conversion to and from a database row. |
| `lib/data/database_helper.dart` | Opens the database and creates `ProductTable`. |
| `lib/data/product_dao.dart` | All SQL queries (create, read, update, delete). |
| `lib/providers/product_provider.dart` | State of the product list and the active search. |
| `lib/screens/main_screen.dart` | Search bar, product grid and dialogs. |
| `lib/screens/product_form_screen.dart` | Add and Edit form. |
| `lib/widgets/product_cards.dart` | Grid for phones and small tablets (`ListView` + `Card`). |
| `lib/widgets/product_table.dart` | Grid for wide screens (`DataTable`). |
| `lib/widgets/stock_label.dart` | Stock text. |
| `lib/utils/validators.dart` | Form validation rules. |
| `lib/utils/formatters.dart` | Price format. |
| `test/` | Validation, database and user flow tests. |
| `tools/package_submission.py` | Creates the submission ZIP. |

## Scope and limitations

- Barcodes are typed by hand; the app does not scan them with the camera.
- The project includes Android and iOS. `sqflite` does not support web, Windows or Linux by itself, so `flutter run -d chrome` is not available.

## License

MIT, see `LICENSE`.

## Submission

Public repository: https://github.com/krainox02/40312440132_22652290356_Barcode_Store_HW4

The source ZIP, `ata_turan_tarik_ata_kilic_Assignment4.zip`, has the names of both team members in its file name and contains the same files as the repository. It excludes `build/`, `.dart_tool/`, IDE files and local SDK paths. Recreate it in `output/` with `python3 tools/package_submission.py`.

Due **January 3, 2027, 23:59 (UTC+3)**.
