# Emiel Event Planners — Billing Application

An offline-first Android billing and quotation application built exclusively for **Emiel Event Planners** using Flutter, Riverpod, and SQLite.

## Key Features

- **Offline-First Local Storage**: All business data is stored locally in SQLite (`sqflite`) with zero mandatory backend or login.
- **Dashboard**: Real-time KPIs (total invoiced, draft/outstanding amount, generated vs. draft counts), recent invoices, quick access tiles, and a prominent **Create New Invoice** workflow.
- **Service Catalogue**: Manage individual event services with categories, unit types (`per event`, `per day`, `per hour`, `per person`), search, filtering, and active/inactive status.
- **Event Package Management**: Bundle catalogue services and custom items into packages with automatic savings calculation, custom package pricing, and package duplication.
- **Historical Price & Package Independence**:
  - Every invoice stores an independent snapshot of customer details, event details, service names, descriptions, unit prices, quantities, and totals.
  - Editing service prices or package contents in the catalogue never modifies historical invoices.
  - Customising a package during invoice creation creates an invoice-specific copy without altering the saved package, with an option to save the customised version as a new package.
- **Customer Management**: Client directory with search, invoice history, total invoiced amount, and inline creation during invoice generation.
- **5-Step Invoice Creation**: Customer -> Event Details -> Services & Packages -> Billing Summary (fixed or percentage discount, no GST) -> Live A4 PDF Preview, Save & Share.
- **Branded A4 PDF Generation**: Multi-page A4 PDFs with the **Emiel Event Planners** logo, configurable brand colours, Indian Rupee (`₹`) formatting via bundled offline `NotoSans` fonts, terms, and customisable footer.
- **Settings & Backup/Restore**: Configure business profile, logo, invoice numbering prefix/sequence, light/dark/system theme, brand colour palettes, and full JSON database backup export/restore.

## Tech Stack

- **Framework**: Flutter (Dart)
- **State Management**: `flutter_riverpod`
- **Database**: `sqflite` (SQLite)
- **PDF & Printing**: `pdf`, `printing`, `share_plus`
- **Pickers & Formatting**: `image_picker`, `file_picker`, `intl`, `uuid`, `path_provider`

## Project Structure

```text
lib/
  app.dart
  main.dart
  core/
    theme/        # Material 3 light/dark themes & brand palette tokens
    utils/        # INR currency & date formatters
    widgets/      # Reusable cards, brand logo, empty states, dialogs, badges
  data/
    db/           # SQLite schema, migrations, seed data, backup/restore
    models/       # Data models (BusinessProfile, ServiceItem, EventPackage, Customer, Invoice, etc.)
    repositories/ # Data access repositories
  providers/      # Riverpod providers & 5-step invoice wizard state
  features/
    navigation/   # 5-tab bottom navigation shell
    dashboard/    # Overview & KPIs
    services/     # Service catalogue management
    packages/     # Package builder & management
    customers/    # Client directory & history
    invoices/     # Invoice history, detail view & 5-step creation wizard
    pdf/          # A4 PDF generator
    settings/     # Business profile, appearance & backup/restore
```

## Getting Started

### Prerequisites

- Flutter SDK (`>=3.14.0` Dart SDK)
- Android SDK & JDK 17 (for Android builds)

### Run Tests

```bash
flutter pub get
flutter test
```

### Build Release APK

```bash
flutter build apk --release
```

The release APK is generated at `build/app/outputs/flutter-apk/app-release.apk`.
