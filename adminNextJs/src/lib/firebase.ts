import { initializeApp, getApps, getApp } from "firebase/app";
import { getDatabase } from "firebase/database";
import { getAuth } from "firebase/auth";

export const firebaseConfig = {
  apiKey: "AIzaSyAMTI-xVId1DTz9DS0-LEJZhF-eAFv352c",
  authDomain: "everyone-2de50.firebaseapp.com",
  databaseURL: "https://everyone-2de50-default-rtdb.firebaseio.com",
  projectId: "everyone-2de50",
  storageBucket: "everyone-2de50.appspot.com",
  messagingSenderId: "311663641676",
  appId: "1:311663641676:web:e4cf8001ceacd074b8a0e9"
};

const app = getApps().length > 0 ? getApp() : initializeApp(firebaseConfig);
export const rtdb = getDatabase(app);
export const auth = getAuth(app);
