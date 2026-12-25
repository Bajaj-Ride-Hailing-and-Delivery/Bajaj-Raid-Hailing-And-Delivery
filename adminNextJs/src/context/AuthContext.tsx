"use client";

import React, { createContext, useContext, useState, useEffect } from "react";
import { useRouter } from "next/navigation";
import { ref, set, get } from "firebase/database";
import { rtdb } from "@/lib/firebase";
import { djangoApi } from "@/lib/djangoApi";

export type UserRole = "admin" | "passenger" | "driver";

export interface AuthUser {
  uid: string;
  email: string;
  role: UserRole;
  name: string;
  phone: string;
  // Driver specific
  kebele?: string;
  carDetails?: string;
  plateNumber?: string;
  vehicleType?: string;
  earnings?: number;
  rating?: string;
  status?: string;
}

export interface SignupData {
  role: UserRole;
  name: string;
  email: string;
  phone: string;
  password?: string;
  // Driver fields
  kebele?: string;
  plateNumber?: string;
  carModel?: string;
  carColor?: string;
}

interface AuthContextType {
  user: AuthUser | null;
  role: UserRole | null;
  isLoading: boolean;
  isAuthenticated: boolean;
  demoLogin: (role: UserRole) => Promise<AuthUser>;
  login: (role: UserRole, identifier: string, pass: string) => Promise<{ success: boolean; error?: string }>;
  signup: (data: SignupData) => Promise<{ success: boolean; error?: string }>;
  logout: () => void;
  updateUser: (data: Partial<AuthUser>) => void;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

// Pre-configured Verified Demo Accounts
export const DEMO_ADMIN: AuthUser = {
  uid: "admin_master_01",
  email: "admin@debremarkos.gov.et",
  role: "admin",
  name: "Municipal Inspector / ተቆጣጣሪ",
  phone: "+251 58 771 1234",
};

export const DEMO_PASSENGER: AuthUser = {
  uid: "passenger_kassahun_01",
  email: "passenger@debremarkos.et",
  role: "passenger",
  name: "Kassahun Mengesha (ተሳፋሪ)",
  phone: "+251 91 123 4567",
};

export const DEMO_DRIVER: AuthUser = {
  uid: "DM_DRV_02",
  email: "abebe.w@debremarkos.et",
  role: "driver",
  name: "Abebe Worku (አበበ ወርቁ)",
  phone: "+251 91 144 5566",
  kebele: "Kebele 05 (Bus Terminal)",
  carDetails: "Bajaj RE 4-Stroke (Forest Green)",
  plateNumber: "3-12890 AM",
  vehicleType: "Bajaj",
  earnings: 2120.0,
  rating: "5.0",
  status: "online",
};

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<AuthUser | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const router = useRouter();

  useEffect(() => {
    try {
      const stored = localStorage.getItem("dm_auth_user");
      if (stored) {
        setUser(JSON.parse(stored));
      }
    } catch (e) {
      console.error("Failed to load stored user", e);
    } finally {
      setIsLoading(false);
    }
  }, []);

  const saveUserSession = (authUser: AuthUser) => {
    setUser(authUser);
    localStorage.setItem("dm_auth_user", JSON.stringify(authUser));
    localStorage.setItem("dm_active_role", authUser.role);
    if (authUser.role === "admin") {
      localStorage.setItem("dm_admin_logged", "true");
      localStorage.setItem("admin_token", "admin_session_" + Date.now());
    }
  };

  const demoLogin = async (role: UserRole): Promise<AuthUser> => {
    let targetUser: AuthUser;
    let targetRoute = "/";

    if (role === "admin") {
      targetUser = DEMO_ADMIN;
      targetRoute = "/dashboard";
    } else if (role === "passenger") {
      targetUser = DEMO_PASSENGER;
      targetRoute = "/passenger";
    } else {
      targetUser = DEMO_DRIVER;
      targetRoute = "/driver";
    }

    // Save in RTDB if driver or passenger
    try {
      if (role === "passenger") {
        await set(ref(rtdb, `users/${targetUser.uid}`), {
          id: targetUser.uid,
          name: targetUser.name,
          email: targetUser.email,
          phone: targetUser.phone,
          blockStatus: "no",
        });
      } else if (role === "driver") {
        await set(ref(rtdb, `drivers/${targetUser.uid}`), {
          id: targetUser.uid,
          name: targetUser.name,
          email: targetUser.email,
          phone: targetUser.phone,
          status: "online",
          earnings: String(targetUser.earnings || 2120.0),
          driverRattings: targetUser.rating || "5.0",
          car_details: {
            carModel: "Bajaj RE 4-Stroke",
            carColor: "Forest Green",
            carNumber: targetUser.plateNumber || "3-12890 AM",
            type: "Bajaj",
          },
          vehicleInfo: {
            brand: "Bajaj RE 4-Stroke",
            color: "Forest Green",
            registrationPlateNumber: targetUser.plateNumber || "3-12890 AM",
            type: "Bajaj",
          },
          location: {
            latitude: 10.3362,
            longitude: 37.7292,
            heading: 0,
            updatedAt: Date.now(),
          },
        });
      }
    } catch (e) {
      console.warn("RTDB sync error during demo login:", e);
    }

    saveUserSession(targetUser);
    router.push(targetRoute);
    return targetUser;
  };

  const login = async (
    role: UserRole,
    identifier: string,
    pass: string
  ): Promise<{ success: boolean; error?: string }> => {
    if (!identifier.trim() || !pass.trim()) {
      return { success: false, error: "Please enter your email/phone and password" };
    }

    if (role === "admin") {
      try {
        const result = await djangoApi.login(identifier, pass);
        if (!result.ok) {
          return {
            success: false,
            error: result.data?.error || "Invalid administrator credentials",
          };
        }
        if (result.data?.user?.role !== "admin" && !result.data?.user?.is_staff) {
          localStorage.removeItem("django_access_token");
          localStorage.removeItem("django_refresh_token");
          return {
            success: false,
            error: "This account does not have administrator access.",
          };
        }
        const adminUser: AuthUser = {
          uid: String(result.data.user.id),
          email: result.data.user.email || identifier,
          role: "admin",
          name: result.data.user.full_name || result.data.user.username,
          phone: result.data.user.phone_number || "",
        };
        saveUserSession(adminUser);
        router.push("/dashboard");
        return { success: true };
      } catch {
        return {
          success: false,
          error: "Could not connect to the administration service.",
        };
      }
    }

    if (role === "passenger") {
      const passengerUser: AuthUser = {
        uid: "p_" + Date.now().toString(36),
        email: identifier.includes("@") ? identifier : `${identifier}@debremarkos.et`,
        phone: identifier.includes("@") ? "+251911000000" : identifier,
        name: identifier.split("@")[0].toUpperCase() || "Passenger",
        role: "passenger",
      };

      try {
        await set(ref(rtdb, `users/${passengerUser.uid}`), {
          id: passengerUser.uid,
          name: passengerUser.name,
          email: passengerUser.email,
          phone: passengerUser.phone,
          blockStatus: "no",
        });
      } catch (e) {
        console.warn("RTDB write warning:", e);
      }

      saveUserSession(passengerUser);
      router.push("/passenger");
      return { success: true };
    }

    if (role === "driver") {
      const driverUser: AuthUser = {
        uid: "drv_" + Date.now().toString(36),
        email: identifier.includes("@") ? identifier : `${identifier}@debremarkos.et`,
        phone: identifier.includes("@") ? "+251912000000" : identifier,
        name: identifier.split("@")[0].toUpperCase() || "Bajaj Driver",
        role: "driver",
        carDetails: "Bajaj RE 205 (Blue)",
        plateNumber: "3-AA-5512",
        earnings: 0,
        rating: "5.0",
        status: "online",
      };

      try {
        await set(ref(rtdb, `drivers/${driverUser.uid}`), {
          id: driverUser.uid,
          name: driverUser.name,
          email: driverUser.email,
          phone: driverUser.phone,
          status: "online",
          earnings: "0.00",
          driverRattings: "5.0",
          car_details: {
            carModel: "Bajaj RE 205",
            carColor: "Blue",
            carNumber: "3-AA-5512",
            type: "Bajaj",
          },
        });
      } catch (e) {
        console.warn("RTDB driver write warning:", e);
      }

      saveUserSession(driverUser);
      router.push("/driver");
      return { success: true };
    }

    return { success: false, error: "Role not recognized" };
  };

  const signup = async (data: SignupData): Promise<{ success: boolean; error?: string }> => {
    if (!data.name.trim() || !data.phone.trim()) {
      return { success: false, error: "Please enter your full name and phone number" };
    }

    const uid = `${data.role}_${Date.now()}`;
    const newUser: AuthUser = {
      uid,
      name: data.name.trim(),
      email: data.email.trim() || `${data.phone}@debremarkos.et`,
      phone: data.phone.trim(),
      role: data.role,
    };

    if (data.role === "passenger") {
      try {
        await set(ref(rtdb, `users/${uid}`), {
          id: uid,
          name: newUser.name,
          email: newUser.email,
          phone: newUser.phone,
          blockStatus: "no",
        });
      } catch (e) {
        console.warn("RTDB user register error:", e);
      }
      saveUserSession(newUser);
      router.push("/passenger");
      return { success: true };
    }

    if (data.role === "driver") {
      newUser.kebele = data.kebele || "Kebele 01";
      newUser.plateNumber = data.plateNumber || "3-AA-0000";
      newUser.carDetails = `${data.carModel || "Bajaj RE"} (${data.carColor || "Blue"})`;
      newUser.vehicleType = "Bajaj";
      newUser.earnings = 0;
      newUser.rating = "5.0";
      newUser.status = "online";

      try {
        await set(ref(rtdb, `drivers/${uid}`), {
          id: uid,
          name: newUser.name,
          email: newUser.email,
          phone: newUser.phone,
          address: `Debre Markos, ${newUser.kebele}`,
          status: "online",
          earnings: "0.00",
          driverRattings: "5.0",
          blockStatus: "no",
          car_details: {
            carModel: data.carModel || "Bajaj RE",
            carColor: data.carColor || "Blue",
            carNumber: newUser.plateNumber,
            type: "Bajaj",
          },
          vehicleInfo: {
            brand: data.carModel || "Bajaj RE",
            color: data.carColor || "Blue",
            registrationPlateNumber: newUser.plateNumber,
            type: "Bajaj",
          },
          location: {
            latitude: 10.3362,
            longitude: 37.7292,
            heading: 0,
            updatedAt: Date.now(),
          },
        });
      } catch (e) {
        console.warn("RTDB driver register error:", e);
      }
      saveUserSession(newUser);
      router.push("/driver");
      return { success: true };
    }

    return { success: false, error: "Invalid role selected" };
  };

  const logout = () => {
    setUser(null);
    localStorage.removeItem("dm_auth_user");
    localStorage.removeItem("dm_active_role");
    localStorage.removeItem("dm_admin_logged");
    localStorage.removeItem("admin_token");
    localStorage.removeItem("django_access_token");
    localStorage.removeItem("django_refresh_token");
    router.push("/");
  };

  const updateUser = (data: Partial<AuthUser>) => {
    if (!user) return;
    const updated = { ...user, ...data };
    saveUserSession(updated);
  };

  return (
    <AuthContext.Provider
      value={{
        user,
        role: user?.role || null,
        isLoading,
        isAuthenticated: !!user,
        demoLogin,
        login,
        signup,
        logout,
        updateUser,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error("useAuth must be used within an AuthProvider");
  }
  return context;
}
