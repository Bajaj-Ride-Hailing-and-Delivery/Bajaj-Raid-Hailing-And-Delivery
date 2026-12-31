"use client";

import React, { createContext, useContext, useState, useEffect } from "react";
import { useRouter } from "next/navigation";
import {
  djangoApi,
  type DjangoAuthUser,
  type DriverDocumentField,
} from "@/lib/djangoApi";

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
  isOnline?: boolean;
  currentLatitude?: number | null;
  currentLongitude?: number | null;
}

export interface SignupData {
  role: UserRole;
  name: string;
  email: string;
  phone: string;
  password: string;
  // Driver fields
  kebele?: string;
  licenseNumber?: string;
  kebeleIdNumber?: string;
  plateNumber?: string;
  vehicleType?: string;
  carModel?: string;
  carColor?: string;
  vehicleProductionYear?: number;
  driverDocuments?: Record<DriverDocumentField, File>;
}

interface AuthContextType {
  user: AuthUser | null;
  role: UserRole | null;
  isLoading: boolean;
  isAuthenticated: boolean;
  login: (role: UserRole, identifier: string, pass: string) => Promise<{ success: boolean; error?: string }>;
  signup: (data: SignupData) => Promise<{ success: boolean; error?: string }>;
  logout: () => void;
  updateUser: (data: Partial<AuthUser>) => void;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

function toAuthUser(account: DjangoAuthUser, emailFallback = ""): AuthUser {
  const profile = account.driver_profile;
  return {
    uid: String(account.id),
    email: account.email || emailFallback,
    role: account.role,
    name: account.full_name || account.username,
    phone: account.phone_number || "",
    kebele: profile?.kebele,
    carDetails: profile?.bajaj_model,
    plateNumber: profile?.vehicle_plate,
    vehicleType: profile?.vehicle_type?.name || "Bajaj",
    earnings: 0,
    rating: profile?.average_rating?.toFixed(1) || "5.0",
    status: profile?.status,
    isOnline: profile?.is_online ?? false,
    currentLatitude: profile?.current_latitude,
    currentLongitude: profile?.current_longitude,
  };
}

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<AuthUser | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const router = useRouter();

  useEffect(() => {
    try {
      const stored = localStorage.getItem("dm_auth_user");
      const accessToken = localStorage.getItem("django_access_token");
      const refreshToken = localStorage.getItem("django_refresh_token");
      if (stored && accessToken && refreshToken) {
        setUser(JSON.parse(stored));
      } else {
        localStorage.removeItem("dm_auth_user");
        localStorage.removeItem("dm_active_role");
        localStorage.removeItem("dm_admin_logged");
        localStorage.removeItem("admin_token");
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
    localStorage.removeItem("dm_admin_logged");
    localStorage.removeItem("admin_token");
  };

  const login = async (
    role: UserRole,
    identifier: string,
    pass: string
  ): Promise<{ success: boolean; error?: string }> => {
    if (!identifier.trim() || !pass.trim()) {
      return { success: false, error: "Please enter your email/phone and password" };
    }

    try {
      const result = await djangoApi.login(identifier, pass);
      const account = result.data?.user;
      if (!result.ok || !account || !result.data.tokens) {
        return {
          success: false,
          error: result.data?.error || "Authentication response was incomplete.",
        };
      }
      if (account.role !== role) {
        localStorage.removeItem("django_access_token");
        localStorage.removeItem("django_refresh_token");
        return {
          success: false,
          error: `This account is registered as ${account.role}, not ${role}.`,
        };
      }
      if (role === "driver" && !account.driver_profile) {
        localStorage.removeItem("django_access_token");
        localStorage.removeItem("django_refresh_token");
        return {
          success: false,
          error: "This driver account has no driver profile.",
        };
      }

      saveUserSession(toAuthUser(account, identifier.includes("@") ? identifier : ""));
      router.push(role === "admin" ? "/dashboard" : `/${role}`);
      return { success: true };
    } catch (error) {
      return {
        success: false,
        error: error instanceof Error ? error.message : "Could not connect to the authentication service.",
      };
    }
  };

  const signup = async (data: SignupData): Promise<{ success: boolean; error?: string }> => {
    if (!data.name.trim() || !data.phone.trim()) {
      return { success: false, error: "Please enter your full name and phone number" };
    }
    if (data.role === "admin") {
      return { success: false, error: "Administrator accounts cannot be created through public registration." };
    }

    try {
      const digits = data.phone.replace(/\D/g, "");
      const result = await djangoApi.registerAccount({
        username: data.email.trim() || `user_${digits}`,
        full_name: data.name.trim(),
        phone_number: data.phone.trim(),
        email: data.email.trim(),
        password: data.password,
        role: data.role,
        kebele: data.kebele,
        license_number: data.licenseNumber,
        kebele_id_number: data.kebeleIdNumber,
        vehicle_plate: data.plateNumber,
        vehicle_type: data.vehicleType,
        bajaj_model: data.carModel,
        vehicle_color: data.carColor,
        vehicle_production_year: data.vehicleProductionYear,
        driver_documents: data.driverDocuments,
      });
      const account = result.data?.user;
      if (!result.ok || !account || !result.data.tokens) {
        return {
          success: false,
          error: result.data?.error || "Registration response was incomplete.",
        };
      }
      if (account.role !== data.role) {
        localStorage.removeItem("django_access_token");
        localStorage.removeItem("django_refresh_token");
        return { success: false, error: "The registered account role did not match your selection." };
      }
      if (data.role === "driver" && !account.driver_profile) {
        localStorage.removeItem("django_access_token");
        localStorage.removeItem("django_refresh_token");
        return { success: false, error: "Registration did not return a driver profile." };
      }
      saveUserSession(toAuthUser(account, data.email.trim()));
      router.push(`/${data.role}`);
      return { success: true };
    } catch (error) {
      return {
        success: false,
        error: error instanceof Error ? error.message : "Could not connect to the registration service.",
      };
    }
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
