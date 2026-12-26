# Barcode Product App
**BIM493 - Mobile Programming I | Assignment #4**

A Flutter mobile application that lets users quickly find store products by barcode and view their name, price and stock information in a clean, responsive grid. Products can be added, edited and deleted, and all data is stored locally in an SQLite database using `sqflite`, with `provider` for state management.

---

## Team Information & Contributions

| Member Name | Student ID | Contribution |
| :--- | :--- | :--- |
| **Burak Haşimoğlu** | `50206821060` | Product model and price calculation, SQLite database and DAO, add/edit form with validation, and the related tests. |
| **Ahmet Melih Bulut** | `57844176248` | State management with Provider, responsive product grid, barcode search and dialogs, delete confirmation, and the related tests. |

---

## Required Flutter Version

This project was built and validated on **Flutter 3.50.4** on the **Stable channel**

---

## Setup & Running the Application

### Prerequisites
- Flutter SDK `3.50.4` installed on the `stable` channel.
- An active Android emulator or connected Android device (iOS requires a Mac).

### Setup Commands
1. Clone the repository and navigate into the project directory:
   ```bash
   git clone https://github.com/B4rakH/bim493_hw4.git
   cd bim493_hw4
   ```
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
3. Run static analysis (expected: 0 issues):
   ```bash
   flutter analyze
   ```
4. Run the automated test suite:
   ```bash
   flutter test
   ```
5. Launch the application:
   ```bash
   flutter run
   ```

---

## Screenshots

| Main Screen | Product Form | Search Result | Product Not Found |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/main.png" width="200" alt="Main screen with product cards"> | <img src="screenshots/form.png" width="200" alt="Add product form"> | <img src="screenshots/search.png" width="200" alt="Search result showing one product"> | <img src="screenshots/not_found.png" width="200" alt="Product not found dialog"> |

---

## Project Structure

```
bim493_hw4/
├── lib/
│   ├── data/
│   │   └── product_dao.dart             # Creates ProductTable and runs the CRUD queries
│   ├── models/
│   │   └── product.dart                 # Product model, map conversion and price calculation
│   ├── providers/
│   │   └── product_provider.dart        # Visible products, search state and UI refresh
│   ├── screens/
│   │   ├── home_screen.dart             # Barcode search, product grid and dialogs
│   │   └── product_form_screen.dart     # Shared Add/Edit form with validation
│   └── main.dart                        # Application entry point
├── test/
│   ├── fake_product_dao.dart            # In-memory DAO used by the tests
│   ├── product_test.dart                # 2 model tests
│   ├── product_dao_test.dart            # 7 database tests
│   ├── product_provider_test.dart       # 8 state management tests
│   ├── product_form_screen_test.dart    # 15 widget tests for the Add/Edit form
│   └── home_screen_test.dart            # 19 widget tests for the main screen and search
├── screenshots/
├── pubspec.yaml
└── README.md
```

---

## Features & Implementation Overview

1. **Database Model (`ProductTable`):**

   | Column | Type | Rule |
   | :--- | :--- | :--- |
   | **BarcodeNo** | `TEXT` | Primary key |
   | **ProductName** | `TEXT` | Not null |
   | **Category** | `TEXT` | Not null |
   | **UnitPrice** | `REAL` | Not null |
   | **TaxRate** | `INTEGER` | Not null |
   | **Price** | `REAL` | Not null |
   | **StockInfo** | `INTEGER` | Optional (can be null) |

2. **Product Grid:**
   - Each card shows the product name, barcode, category, stock and price, with Edit and Delete buttons.
   - Products without stock information show `Stock: Not specified`.
   - The number of columns depends on the screen width, and cards grow with the system font size.

3. **Barcode Search:**
   - If the barcode exists, only that product is displayed. `Show all products` returns to the full grid.
   - If it does not exist, a dialog asks `Product not found. Would you like to add a new product?` and `Yes` opens the form with the barcode filled in.

4. **Add & Edit Form:**
   - Both screens use the same form with `Save` and `Cancel` buttons.
   - The price is calculated automatically: `Price = UnitPrice × (1 + TaxRate / 100)`.
   - The barcode cannot be changed while editing because it is the primary key.

   | Field | Validation |
   | :--- | :--- |
   | **Barcode** | Required, digits only, must be unique |
   | **Product name, Category** | Required |
   | **Unit price** | Required, greater than 0 (accepts `12.50` and `12,50`) |
   | **Tax rate** | Required, whole number from 0 to 100 |
   | **Stock** | Optional, whole number, 0 or more |

5. **Delete, Messages & Refresh:**
   - Deleting a product requires confirmation in a dialog.
   - Success and error messages are shown after each operation.
   - `ProductProvider` reloads the products after every change, so the grid is always up to date.

---

## Test Cases Checklist

| Requirement / Case | Description | Status |
| :--- | :--- | :---: |
| **Duplicate Barcode** | Adding an existing barcode shows an error and keeps the original product. | Checked |
| **Empty Fields** | Empty required fields, or fields with only spaces, show `This field is required`. | Checked |
| **Negative Stock** | A negative stock value is rejected; an empty stock is saved as null. | Checked |
| **Invalid Price & Tax** | Zero, negative or non-numeric prices and a tax rate above 100 are rejected. | Checked |
| **Price Calculation** | `12,50` with 20% tax gives `15.00`. | Checked |
| **Barcode Search** | A match is shown alone; an unknown barcode opens the dialog; an empty search shows a message. | Checked |
| **Leading Zeros** | Barcode `00123` is stored and found exactly as entered. | Checked |
| **Edit & Delete** | Editing updates the grid; deleting requires confirmation. | Checked |
| **Data Persistence** | Products remain after the database is closed and reopened. | Checked |
| **Database Errors** | A failed save, search or delete shows a message. | Checked |
| **Responsive Layout** | No overflow on small, landscape and wide screens, including large system fonts. | Checked |

All cases are verified via `flutter test` in the `test/` folder. The main flows were also checked on an Android 15 emulator, including data persistence after closing the app.

---

## Known Limitations

- **Local Data Only:** Products are stored on the device and are not synchronized between devices.
- **Manual Barcode Entry:** Barcodes are typed by hand; there is no camera scanner. Only numeric barcodes are supported.
- **Platforms:** The project targets Android and iOS. It was tested on Android only.
- **Sorting:** Product names starting with Turkish letters such as `Ç` are listed after `Z`.
