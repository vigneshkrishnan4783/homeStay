importScripts("https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.14.1/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: "AIzaSyBwzknbH7SKkc68BJoZK7a-q2fikgxWWaM",
  authDomain: "homestay-713fb.firebaseapp.com",
  projectId: "homestay-713fb",
  storageBucket: "homestay-713fb.firebasestorage.app",
  messagingSenderId: "166201673409",
  appId: "1:166201673409:web:43b473e38e61f304bab640",
  measurementId: "G-EJH10YNKTC"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const notificationTitle = payload.notification?.title || "Nakshatra Homestay";
  const notificationOptions = {
    body: payload.notification?.body || "Rent reminder update",
  };
  self.registration.showNotification(notificationTitle, notificationOptions);
});
