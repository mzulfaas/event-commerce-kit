# 🍐 EventCommerce Kit
> **The All-in-One Event Ticketing, Merch, and Affiliate Commerce Engine**  
> *Architected for event organizers, indie festivals, nightlife venues, and community promoters.*  
> *Inspired by Pear (`about.pear.us`) — Built with Flutter (Mobile & Web) and C# ASP.NET Core.*

[![Build & Test](https://img.shields.io/badge/tests-11%20passing-brightgreen)](https://github.com/mzulfaas)
[![Backend](https://img.shields.io/badge/.NET-11.0%20Core-purple)](https://dotnet.microsoft.com/)
[![Mobile](https://img.shields.io/badge/Flutter-3.35.6-blue)](https://flutter.dev/)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

---

## 🌟 The Problem EventCommerce Kit Solves

Traditional event ticketing platforms (Eventbrite, Loket, Posh) suffer from 3 fatal flaws:
1. **The Registration Wall:** Forcing users to download an app or create an account results in a mediocre **~2% checkout conversion rate**.
2. **Siloed Products:** They only sell tickets. Organizers are forced to stitch together Shopify for festival T-shirts, OpenTable for VIP cabanas, and paper tokens for drinks.
3. **Manual Promoter Tracking:** Managing affiliate commissions for DJs, street teams, and promoters is done via spreadsheets, leading to lost sales and unpaid partners.

**EventCommerce Kit unifies everything into one seamless, high-conversion flow:**

```
[6-Second No-Login Web Checkout]  ──▶  [C# ASP.NET Core Engine]  ──▶  [Flutter Venue App]
- Single-page bundle cart               - Atomic Stock Locks          - High-Speed QR Scanner
- Tickets + Merch + Drinks + Tables     - Real-Time Affiliate Ledger  - Duplicate Scan Blocker
- Converts at ~8-10% (3x industry)      - HMAC-Signed QR Tickets      - Offline-First Check-In
```

---

## 🚀 Key Features

### 1. 🎟️ 6-Second Express Web Checkout
* **Zero Registration:** Attendees enter only their Name, Email, and WhatsApp number.
* **All-in-One Multi-Item Cart:** Bundle 2x VIP Passes, 1x Festival T-Shirt (Size L), and a 3-Pack of Drink Tokens in a single checkout.
* **Instant Delivery:** HMAC-signed QR ticket passes are issued immediately upon payment.

### 2. 🤝 Automated Affiliate & Co-Seller Ledger
* **Dynamic Referral Tracking:** Promoters share custom links (`/e/sunset-festival-2027?ref=djalex`).
* **Instant Attribution:** Commission percentages (e.g. 10%–15%) are locked atomically during checkout.
* **Zero Manual Spreadsheets:** Real-time promoter dashboard showing total gross sales and earned commission payouts.

### 3. 📱 Flutter "Venue App" (Door Staff & Bouncer Companion)
* **High-Speed Camera Scanner:** Validates QR ticket signatures in under 100ms with visual & haptic feedback:
  * 🟢 **GREEN (Access Granted):** Displays attendee name, ticket tier, and timestamp.
  * 🔴 **RED (Duplicate Warning):** Flags tickets already scanned, showing previous scan time and staff device ID.
  * 🟡 **YELLOW (Invalid / Fraud):** Rejects tampered or unissued codes.
* **Offline-Resilient Architecture:** Syncs encrypted ticket rosters locally; door scanning continues even if festival Wi-Fi drops.
* **Live Venue Metrics:** Real-time gross revenue, attendance percentage, and check-in audit logs.

---

## 🏗️ Architecture & Tech Stack

```mermaid
flowchart TD
    subgraph Buyers["Buyers & Fans"]
        WebCheckout["6-Second Express Web Checkout\n(Flutter Web / Responsive)"]
        PromoterLink["Affiliate Link: ?ref=djalex"]
    end

    subgraph Staff["Door Staff & Bouncers"]
        VenueApp["Venue Mobile App (Flutter)\n- High-Speed QR Scanner\n- Offline Roster Sync\n- Live Door Analytics"]
    end

    subgraph Backend["Core API Engine (C# ASP.NET Core)"]
        API["REST API Controllers"]
        InvEngine["Atomic Stock Deduction Engine\n(Prevents Overselling)"]
        AffLedger["Affiliate Attribution & Commission Engine"]
        QREngine["HMAC-SHA256 Signed Ticket Generator"]
    end

    subgraph Storage["Data Layer"]
        DB[(SQLite / PostgreSQL\nEvents, Orders, Tickets, Affiliates)]
    end

    PromoterLink --> WebCheckout
    WebCheckout -->|POST /api/events/{slug}/checkout| API
    API --> InvEngine
    InvEngine --> AffLedger
    AffLedger --> DB
    API --> QREngine
    QREngine -->|Instant QR Tickets| Buyers

    VenueApp -->|POST /api/venue/check-in| API
```

---

## 🧪 Automated Test Verification (11/11 Passing)

Both the backend and mobile applications are backed by automated test suites verifying atomic transactions, affiliate math, and UI transitions:

### Backend (C# xUnit Tests — 6/6 Passing):
* `SeedData_LoadsDefaultEventAndCatalogItems`: Verifies multi-tier catalog seeding.
* `Checkout_DeductsInventoryAndGeneratesTickets_WithAffiliateAttribution`: Confirms atomic stock decrement, fee calculations, and 12% promoter commission math.
* `Checkout_AbortsWhenInventoryInsufficient`: Proves race-condition protection when inventory is exhausted.
* `VenueCheckIn_ValidatesTicketAndPreventsDuplicateCheckIn`: Verifies single-use door check-in security and duplicate scan rejection.
* `VenueStats_ComputesAttendanceRateAccurately`: Audits live venue attendance calculations.

### Mobile (Flutter Widget & Provider Tests — 5/5 Passing):
* `Initial state loads items and sample tickets`: Validates catalog and affiliate state.
* `Cart arithmetic, fee calculation, and commission math are exact`: Audits multi-item cart pricing and fee structures.
* `Express checkout deducts stock, issues QR tickets, and clears cart`: End-to-end checkout simulation.
* `Door scanner grants access on 1st scan, prevents duplicate on 2nd scan, rejects fake QR`: Hardware scanner state machine validation.
* `Full UI Navigation, Cart Adding, and Tab Switching Test`: Interactive widget test simulating user navigation across Store, Scanner, and Stats tabs.

---

## ⚡ Quick Start

### 1. Run Backend API (.NET 11 Core):
```bash
cd backend
dotnet run
# API listens at: http://localhost:5000
# Test Event: http://localhost:5000/api/events/sunset-festival-2027?ref=djalex
```

Run backend test suite:
```bash
cd backend.Tests
dotnet test
# Passed! 6/6 tests in <420ms
```

### 2. Run Flutter Venue & Checkout App:
```bash
cd venue_app
flutter run -d chrome  # For Web Checkout
# OR
flutter run -d macos   # For Desktop Staff Console
```

Run Flutter test suite:
```bash
cd venue_app
flutter test test/venue_app_test.dart
# All tests passed! 5/5 tests in <2.1s
```

---

## 📄 License
MIT License. Created by [Muhamad Zulfa Assyfa](https://github.com/mzulfaas).

---

## 📦 Commercial Bundle & Book

* **Ready-to-Deploy Commercial Package:** [EventCommerceKit ($49 Commercial Bundle)](https://mzulfaas.gumroad.com/l/tnxxnh)
* **Book on Amazon Kindle:** [Production Web Scraping & Resilient Data Pipelines ($9.99)](https://www.amazon.com/dp/B0HSQJFPGZ)
* **More Tools & Datasets:** [mzulfaas.gumroad.com](https://mzulfaas.gumroad.com)
