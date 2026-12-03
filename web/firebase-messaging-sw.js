importScripts("https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.14.1/firebase-messaging-compat.js");

// Replace apiKey, appId, and messagingSenderId from your Firebase Console -> homestay-713fb -> Web App Config
firebase.initializeApp({
  apiKey: "YOUR_WEB_API_KEY",
  authDomain: "homestay-713fb.firebaseapp.com",
  projectId: "homestay-713fb",
  storageBucket: "homestay-713fb.firebasestorage.app",
  messagingSenderId: "YOUR_MESSAGING_SENDER_ID",
  appId: "YOUR_WEB_APP_ID"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const notificationTitle = payload.notification?.title || "Nakshatra Homestay";
  const notificationOptions = {
    body: payload.notification?.body || "Rent reminder update",
  };
  self.registration.showNotification(notificationTitle, notificationOptions);
});
