<p align="center">
  <img src="assets/images/bee2bix-logo.png" alt="Bee2Bix Logo" height="64" />
</p>

<h1 align="center">Bee2Bix SalesRep Mobile App</h1>

<p align="center">
  <strong>Field Sales, Route Delivery Verification, Shop Payment Collection & Live Warehouse Stock</strong><br />
  Official Flutter mobile companion for <strong>Bee2Bix B2B Wholesale & Inventory Platform</strong> sales representatives and delivery drivers.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-142B3B?style=for-the-badge&logo=flutter&logoColor=F5B942" alt="Flutter" />
  <img src="https://img.shields.io/badge/API-Laravel%20Sanctum%20REST%20v1-F5B942?style=for-the-badge&logo=laravel&logoColor=142B3B" alt="Laravel API" />
  <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20PWA%20%7C%20Web-047857?style=for-the-badge" alt="Platforms" />
</p>

---

## Core Capabilities

| Module | What Field Sales Reps Can Do |
| :--- | :--- |
| **Live Route Home** | Real-time KPI cards (`Out for Delivery`, `Delivered Today` + `Total Deliveries`, `Pending Slips`, `In-Stock SKUs`), 1-tap **Scan Delivery QR**, and live dispatch chime alerts. |
| **Assigned Deliveries** | Filter by status (`Out for Delivery`, `All Assigned`, `Delivered`, `Ready`) & time period (`All Time`, `Today`, `Weekly`, `Monthly`, `Annually`, `Custom Range`). Confirm handovers via **Camera QR Scan** or **6-Digit OTP**, call shop (`tel:`), open **Google Maps** directions, and print/share **A4 Delivery Invoice PDFs** with distributor logo & Code-128 barcode. |
| **Shop Payments & Slips** | Review & pinch-zoom uploaded bank slips, **Approve / Reject** shop repayments, or tap **`+ Record Payment`** (or **Collect Pay** on COD orders) to log cash, cheque, or bank slip collections on the road. |
| **Live Warehouse Stock** | Instant search & **Camera Barcode Scanner** lookup of distributor warehouse inventory, product images, reorder status, unit wholesale pricing, discounts, and case/pack pricing. |
| **Sales Rep Profile** | Branded Sales Rep ID card (NIC / Employee ID No, linked distributor, contact info), alert sound testing, in-app password change, and single/all-device sign out. |

---

## Tech Stack & Brand System

- **Framework:** Flutter (Dart) with bundled `Saira` (headings) and `Lexend` (body) fonts
- **Brand Palette:** Deep Navy `#142B3B` · Honey Gold `#F5B942` · Clean Surface `#F4F7F9`
- **Backend API:** `https://bee2bix.onrender.com/api/v1` (Laravel Sanctum Bearer Token)
- **Key Packages:** `http`, `shared_preferences`, `mobile_scanner`, `image_picker`, `url_launcher`, `audioplayers`, `pdf`, `printing`, `intl`

---

## Getting Started

```bash
# 1. Install dependencies
flutter pub get

# 2. Run on Android / Chrome Web
flutter run

# 3. Run automated widget & PDF unit tests
flutter test

# 4. Build Android Release APK
flutter build apk --release

# 5. Build iOS-ready PWA (deployed automatically via Vercel)
flutter build web --release --base-href "/" --no-wasm-dry-run
```

---

## iOS PWA Deployment (Vercel)

This repository includes `vercel.json`, `vercel_build.sh`, and Apple standalone PWA tags in `web/index.html` & `web/manifest.json`. Connect the repository on **Vercel** (`Build Command: bash vercel_build.sh`, `Output Directory: build/web`), open the URL in **iPhone Safari**, and tap **Share → Add to Home Screen** for a full-screen native iOS experience.

---

<p align="center">
  <sub>© 2026 <strong>Bee2Bix</strong>. All rights reserved.</sub>
</p>
