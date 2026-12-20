"use client";

import React, { createContext, useContext, useState, useEffect } from "react";
import { Language, Translations, translations, faqsData, FaqItem } from "@/lib/translations";

interface LanguageContextType {
  language: Language;
  setLanguage: (lang: Language) => void;
  toggleLanguage: () => void;
  t: (key: keyof Translations) => string;
  faqs: FaqItem[];
  isAmharic: boolean;
}

const LanguageContext = createContext<LanguageContextType | undefined>(undefined);

export function LanguageProvider({ children }: { children: React.ReactNode }) {
  // Default to Amharic ("am") as Debre Markos primary local language, with instant toggle to English
  const [language, setLanguageState] = useState<Language>("am");

  useEffect(() => {
    // Read stored language preference if exists
    try {
      const saved = localStorage.getItem("dm_taxi_language") as Language | null;
      if (saved === "en" || saved === "am") {
        setLanguageState(saved);
      }
    } catch (e) {
      // LocalStorage access may fail in certain environments
    }
  }, []);

  const setLanguage = (lang: Language) => {
    setLanguageState(lang);
    try {
      localStorage.setItem("dm_taxi_language", lang);
    } catch (e) {}
  };

  const toggleLanguage = () => {
    setLanguage(language === "en" ? "am" : "en");
  };

  const t = (key: keyof Translations): string => {
    const langDict = translations[language] || translations.en;
    return langDict[key] || translations.en[key] || "";
  };

  const faqs = faqsData[language] || faqsData.en;
  const isAmharic = language === "am";

  return (
    <LanguageContext.Provider
      value={{
        language,
        setLanguage,
        toggleLanguage,
        t,
        faqs,
        isAmharic,
      }}
    >
      {children}
    </LanguageContext.Provider>
  );
}

export function useLanguage() {
  const context = useContext(LanguageContext);
  if (!context) {
    throw new Error("useLanguage must be used within a LanguageProvider");
  }
  return context;
}
