# Nakshatra Homestay (நட்சத்திரா ஹோம்ஸ்டே)

Multi-hostel / PG rent, KYC vault, dynamic due-date reminders, Razorpay payments, and WhatsApp-style room complaint management app built with **Flutter** (Android, iOS, Web) and **Firebase** (`homestay-713fb`).

## Features
- **Owner / Admin Dashboard**: Manage multiple hostels dynamically, view paid/pending counts & multi-month defaulters, approve/reject mobile number change requests, view/edit/delete member KYC documents, and reply to room complaints.
- **Dynamic Join-Date Rent Engine**: Calculates billing cycles anchored to each member's join date (1st, 5th, 10th, 15th, etc.), multi-month pending dues, and triggers reminders **1 day before** and **on the due date**.
- **Member Portal & Secure KYC**: Login via Mobile Number or Unique ID. Profile shows Photo, Details, Address (editable), Mobile Number (requires Admin approval to change), and Aadhaar/PAN ID proofs (masked/hidden by default, read-only for members).
- **Razorpay Payment Gateway**: Integrated test-mode checkout for UPI, Cards, and NetBanking.
- **Push Notifications**: Requests notification permission once across Android, iOS, and Web (`firebase_messaging`).

## Firebase Setup (`homestay-713fb`)
1. Open Firebase Console for **`homestay-713fb`** → **Project Settings** → **Your Apps**.
2. Paste your Web/Android/iOS `apiKey`, `appId`, and `messagingSenderId` into `lib/firebase_options.dart` and `web/firebase-messaging-sw.js` (or run `flutterfire configure --project=homestay-713fb`).
3. Deploy `firestore.rules` and `storage.rules` in Firebase Console.
4. *(Optional)* Add your free Razorpay Test Key in `lib/services/payment_service.dart`.

## Run
```bash
flutter pub get
flutter run -d chrome
```
