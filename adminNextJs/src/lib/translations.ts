export type Language = "en" | "am";

export interface Translations {
  // Brand
  brandName: string;
  brandSub: string;
  municipalTag: string;

  // Header Nav
  navMeter: string;
  navServices: string;
  navGallery: string;
  navApps: string;
  navLandmarks: string;
  navFaq: string;
  navAdminPortal: string;
  navLiveDispatch: string;

  // Ticker
  tickerText: string;

  // Hero Section
  heroBadge: string;
  heroHeadline1: string;
  heroHeadlineHighlight: string;
  heroHeadline2: string;
  heroSubhead: string;
  heroFleetOnline: string;
  heroLandmarksIndexed: string;
  heroMapBilling: string;
  heroCalculateBtn: string;
  heroExploreAppsBtn: string;

  // Digital Taxi Meter Section
  meterBadge: string;
  meterTitle: string;
  meterSubtitle: string;
  meterSelectService: string;
  meterRideHailing: string;
  meterParcelDelivery: string;
  meterPickupLandmark: string;
  meterDropoffLandmark: string;
  meterPickupPlaceholder: string;
  meterDropoffPlaceholder: string;
  meterNightSurcharge: string;
  meterNightDescription: string;
  meterResetBtn: string;
  meterCalculatedReceipt: string;
  meterLiveMunicipalRate: string;
  meterEstDistance: string;
  meterEstTravelTime: string;
  meterBaseFare: string;
  meterDistanceCharge: string;
  meterTimeCharge: string;
  meterNightSurchargeFee: string;
  meterTotalFare: string;
  meterPrintBtn: string;
  meterPrintedSuccess: string;

  // Before vs After Section
  impactBadge: string;
  impactTitle: string;
  impactSubtitle: string;
  beforeBadge: string;
  beforeTitle: string;
  before1Title: string;
  before1Desc: string;
  before2Title: string;
  before2Desc: string;
  before3Title: string;
  before3Desc: string;
  afterBadge: string;
  afterTitle: string;
  after1Title: string;
  after1Desc: string;
  after2Title: string;
  after2Desc: string;
  after3Title: string;
  after3Desc: string;

  // Motion Gallery Section
  galleryBadge: string;
  galleryTitle: string;
  gallerySubtitle: string;
  gallerySlideBtn: string;
  galleryFadeBtn: string;
  galleryPauseBtn: string;
  galleryPlayBtn: string;
  galleryPrevBtn: string;
  galleryNextBtn: string;
  galleryFrameCount: string;

  // Dual Service Section
  servicesBadge: string;
  servicesTitle: string;
  servicesSubtitle: string;
  rideTitle: string;
  rideAmTitle: string;
  rideDesc: string;
  rideFeature1: string;
  rideFeature2: string;
  rideFeature3: string;
  rideTariffPill: string;
  parcelTitle: string;
  parcelAmTitle: string;
  parcelDesc: string;
  parcelFeature1: string;
  parcelFeature2: string;
  parcelFeature3: string;
  parcelTariffPill: string;

  // Tri-Subsystem Section
  appsBadge: string;
  appsTitle: string;
  appsSubtitle: string;
  appTabPassenger: string;
  appTabDriver: string;
  appTabAdmin: string;
  passengerClientTitle: string;
  passengerClientDesc: string;
  driverClientTitle: string;
  driverClientDesc: string;
  adminClientTitle: string;
  adminClientDesc: string;

  // Mapping Section
  mapBadge: string;
  mapTitle: string;
  mapDesc: string;
  mapBillPill: string;
  mapLandmarksPill: string;
  mapOfflinePill: string;

  // Landmarks Section
  landmarksBadge: string;
  landmarksTitle: string;
  landmarksSubtitle: string;
  landmarksSearchPlaceholder: string;
  landmarksAllCat: string;
  landmarksAdminCat: string;
  landmarksEduCat: string;
  landmarksTransportCat: string;
  landmarksHealthCat: string;
  landmarksCommercialCat: string;
  landmarksSportsCat: string;

  // Driver Vetting
  driverVettingBadge: string;
  driverVettingTitle: string;
  driverVettingSubtitle: string;
  doc1Title: string;
  doc1Desc: string;
  doc2Title: string;
  doc2Desc: string;
  doc3Title: string;
  doc3Desc: string;
  doc4Title: string;
  doc4Desc: string;

  // FAQ
  faqBadge: string;
  faqTitle: string;
  faqSubtitle: string;

  // Footer
  footerSubhead: string;
  footerSupportDispatch: string;
  footerNavTitle: string;
  footerTechTitle: string;
  footerTechDesc: string;
  footerZeroBilledPill: string;
  footerCopyright: string;

  // Admin Modal
  modalBadge: string;
  modalTitle: string;
  modalSubtitle: string;
  modalEmailLabel: string;
  modalPasswordLabel: string;
  modalDemoBtn: string;
  modalSubmitBtn: string;
  modalLoadingBtn: string;
}

export const translations: Record<Language, Translations> = {
  en: {
    // Brand
    brandName: "Debre Markos Taxi",
    brandSub: "Smart Meter Taxi & Parcel Delivery Platform",
    municipalTag: "MUNICIPAL",

    // Header Nav
    navMeter: "Taxi Meter",
    navServices: "Services",
    navGallery: "Fleet Motion",
    navApps: "Apps",
    navLandmarks: "158 Landmarks",
    navFaq: "FAQ",
    navAdminPortal: "Admin Portal",
    navLiveDispatch: "Live Dispatch",

    // Ticker
    tickerText:
      "DEBRE MARKOS CITY TRANSPORT BUREAU • 158 LANDMARKS ACTIVATED • 0.00 USD GOOGLE BILLING ENGINE • LIVE FLEET: BAJAJS ONLINE • 4-DIGIT PIN PARCEL HANDSHAKE • REALTIME ETB TARIFF ENGINE • OFFICIAL MUNICIPAL TRANSIT SYSTEM •",

    // Hero Section
    heroBadge: "OFFICIAL MUNICIPAL TRANSPORT NETWORK • DEBRE MARKOS",
    heroHeadline1: "FAIR FARES.",
    heroHeadlineHighlight: "SMART METERS.",
    heroHeadline2: "ZERO HAGGLING.",
    heroSubhead:
      "Transforming urban mobility across East Gojjam. Regulated ETB tariff meters for three-wheel Bajajs, secure 4-digit PIN parcel delivery, and 100% zero-cost satellite mapping for Debre Markos.",
    heroFleetOnline: "Bajajs Dispatching",
    heroLandmarksIndexed: "158 Landmarks Indexed",
    heroMapBilling: "0.00 USD Map Billing",
    heroCalculateBtn: "Calculate Trip Fare",
    heroExploreAppsBtn: "Explore The Apps",

    // Digital Taxi Meter Section
    meterBadge: "OFFICIAL MUNICIPAL TARIFF ENGINE",
    meterTitle: "Test The Live Digital Taxi Meter",
    meterSubtitle:
      "Select your pickup and dropoff points from Debre Markos landmarks to see the exact calibrated fare in Ethiopian Birr.",
    meterSelectService: "1. Select Transport Modality",
    meterRideHailing: "Passenger Ride (ሰው ማጓጓዣ)",
    meterParcelDelivery: "Parcel Delivery (ዕቃ ማድረስ)",
    meterPickupLandmark: "2. Pickup Landmark (መነሻ ቦታ)",
    meterDropoffLandmark: "3. Dropoff Destination (መድረሻ ቦታ)",
    meterPickupPlaceholder: "-- Choose Pickup Landmark --",
    meterDropoffPlaceholder: "-- Choose Dropoff Destination --",
    meterNightSurcharge: "Night Hours Rate (After 8:00 PM)",
    meterNightDescription:
      "+25% municipal regulated evening surge active between 8:00 PM and 6:00 AM.",
    meterResetBtn: "Reset Points",
    meterCalculatedReceipt: "MUNICIPAL TARIFF ESTIMATE",
    meterLiveMunicipalRate: "Debre Markos Transport Bureau Calibrated Rate",
    meterEstDistance: "Est. Distance",
    meterEstTravelTime: "Est. Travel Time",
    meterBaseFare: "Base Meter Fare",
    meterDistanceCharge: "Distance Rate",
    meterTimeCharge: "Travel Duration Rate",
    meterNightSurchargeFee: "Night Surge (25%)",
    meterTotalFare: "TOTAL LEGAL FARE",
    meterPrintBtn: "Print Meter Receipt",
    meterPrintedSuccess: "Receipt Sent To Printer",

    // Before vs After Section
    impactBadge: "SYSTEM IMPACT & URBAN REFORM",
    impactTitle: "Before vs. After in Debre Markos",
    impactSubtitle:
      "Why an automated digital taximeter platform changes everyday life for citizens, merchants, and Bajaj operators.",
    beforeBadge: "BEFORE • UNREGULATED TRANSIT",
    beforeTitle: "Arbitrary Haggling & Uncertainty",
    before1Title: "Subjective Fare Demands:",
    before1Desc:
      "Drivers set prices based on rain, night time, or perceived passenger wealth without standard metrics.",
    before2Title: "Lost Parcel Vulnerability:",
    before2Desc:
      "Sending goods with a driver had zero digital paper trail, causing frequent lost or stolen items.",
    before3Title: "Expensive Foreign Tech:",
    before3Desc:
      "Ride-hailing platforms requiring Google Maps Platform charge thousands in USD forex.",
    afterBadge: "NOW • SMART METER PLATFORM",
    afterTitle: "Calibrated Precision & Safety",
    after1Title: "Mathematical ETB Tariff:",
    after1Desc:
      "Distance, base fare, and travel minutes automatically calculated and shown before booking.",
    after2Title: "4-Digit Recipient PIN Handshake:",
    after2Desc:
      "Packages cannot be marked as delivered until the receiver verifies goods and provides the OTP.",
    after3Title: "$0.00 USD Mapping Engine:",
    after3Desc:
      "OpenStreetMap HOT & ESRI Satellite layer saves foreign currency permanently.",

    // Motion Gallery Section
    galleryBadge: "VISUAL MOTION SHOWCASE • የተሽከርካሪዎች እና የመንገዶች ጋሌሪ",
    galleryTitle: "Debre Markos Fleet In Motion",
    gallerySubtitle:
      "Explore real-life transit corridors, Bajaj meter operations, and parcel logistics with smooth side-slide and fade motion animations.",
    gallerySlideBtn: "Side Slide",
    galleryFadeBtn: "Fade Motion",
    galleryPauseBtn: "Pause",
    galleryPlayBtn: "Auto-Slide",
    galleryPrevBtn: "Prev Slide",
    galleryNextBtn: "Next Slide",
    galleryFrameCount: "Frame of 06",

    // Dual Service Section
    servicesBadge: "CORE TRANSPORT MODALITIES",
    servicesTitle: "Two Services. One City Backbone.",
    servicesSubtitle:
      "Engineered specifically for the daily movement of people and commerce across Debre Markos.",
    rideTitle: "Passenger Ride Hailing",
    rideAmTitle: "ሰው ማጓጓዣ",
    rideDesc:
      "Instant Bajaj hailing from anywhere in Debre Markos to any of the 158 surveyed landmarks.",
    rideFeature1: "Real-time GPS GeoFire driver location dispatch",
    rideFeature2: "Driver photo, vehicle plate, & Kebele ID verification",
    rideFeature3: "Cash & Telebirr settlement with zero hidden fees",
    rideTariffPill: "Base Fare: 30 ETB • Distance: 15 ETB/km • Time: 1 ETB/min",
    parcelTitle: "Secure Parcel Delivery",
    parcelAmTitle: "ዕቃ ማድረስ",
    parcelDesc:
      "Same-day express transport for retail goods, documents, and medical supplies with locked PIN handshake.",
    parcelFeature1: "4-Digit recipient security PIN generated upon booking",
    parcelFeature2: "Recipient phone contact & dropoff notes coordination",
    parcelFeature3: "Driver cannot close trip without recipient authentication",
    parcelTariffPill: "Base Fare: 40 ETB • Distance: 18 ETB/km • Protected Handshake",

    // Tri-Subsystem Section
    appsBadge: "TRI-SUBSYSTEM ARCHITECTURE",
    appsTitle: "Three Applications. Zero Friction.",
    appsSubtitle:
      "Built natively with Flutter mobile clients and Next.js municipal administration web console.",
    appTabPassenger: "1. Passenger App",
    appTabDriver: "2. Driver App",
    appTabAdmin: "3. Admin Web Console",
    passengerClientTitle: "The Passenger Experience",
    passengerClientDesc:
      "Passengers in Debre Markos can hail a ride or dispatch a parcel within seconds without ever needing street names.",
    driverClientTitle: "The Driver & Bajaj Meter",
    driverClientDesc:
      "Equips Bajaj operators with a turnkey digital meter, live request notifications, turn-by-turn navigation, and earnings logs.",
    adminClientTitle: "Municipal Command Center",
    adminClientDesc:
      "Empowers the Debre Markos City Administration Transport Bureau to regulate tariffs, track fleet distribution, and verify compliance.",

    // Mapping Section
    mapBadge: "FOREIGN CURRENCY INDEPENDENCE",
    mapTitle: "100% Free Mapping. Zero Google Billing.",
    mapDesc:
      "By routing directly through OpenStreetMap Humanitarian Data (HOT) and ESRI Photorealistic Hybrid Satellite tiles, the Debre Markos Smart Meter Taxi eliminates recurring USD API fees entirely—protecting municipal budgets against forex limits.",
    mapBillPill: "Monthly Map API Bill",
    mapLandmarksPill: "Surveyed Landmarks",
    mapOfflinePill: "Offline Haversine Snap",

    // Landmarks Section
    landmarksBadge: "DEBRE MARKOS CITY DIRECTORY",
    landmarksTitle: "158 Surveyed Landmarks",
    landmarksSubtitle:
      "Search across administrative offices, colleges, hospitals, and commercial hubs indexed across Kebele 01 through 08.",
    landmarksSearchPlaceholder:
      "Search landmark in English or Amharic (e.g., ዩኒቨርሲቲ, Kebele 01, ሆስፒታል)...",
    landmarksAllCat: "All",
    landmarksAdminCat: "Administrative",
    landmarksEduCat: "Education",
    landmarksTransportCat: "Transport",
    landmarksHealthCat: "Health",
    landmarksCommercialCat: "Commercial",
    landmarksSportsCat: "Sports",

    // Driver Vetting
    driverVettingBadge: "MUNICIPAL COMPLIANCE STANDARD",
    driverVettingTitle: "Triple-Layer Driver Vetting",
    driverVettingSubtitle:
      "To ensure passenger safety and security, every operator undergoes mandatory in-person municipal registration at the Transport Bureau.",
    doc1Title: "Kebele Resident ID",
    doc1Desc: "Proof of residence verified across Debre Markos Kebeles 01 to 08.",
    doc2Title: "Commercial Driving License",
    doc2Desc: "Valid three-wheel commercial operating license issued by regional authority.",
    doc3Title: "Vehicle Ownership Libre",
    doc3Desc: "Original municipal chassis registration and annual roadworthiness inspection stamp.",
    doc4Title: "Municipal Badge",
    doc4Desc: "Issuance of unique digital badge synced with municipal dispatch telemetry and passenger app verification.",

    // FAQ
    faqBadge: "REGULATORY CLARIFICATIONS",
    faqTitle: "Frequently Asked Questions",
    faqSubtitle:
      "Official answers from the Debre Markos City Administration Transport Bureau.",

    // Footer
    footerSubhead:
      "The official digital transit and parcel delivery platform engineered for the City of Debre Markos, East Gojjam, Amhara, Ethiopia.",
    footerSupportDispatch: "Support & Emergency Dispatch:",
    footerNavTitle: "System Navigation",
    footerTechTitle: "Technical Compliance",
    footerTechDesc:
      "Built with Flutter (Android Native), Next.js 14, Firebase Realtime Database, OpenStreetMap HOT, and ESRI Photorealistic Hybrid Satellite.",
    footerZeroBilledPill: "Zero Foreign Billing ($0.00 USD) • 100% Ethiopian Sovereign Mapping",
    footerCopyright:
      "© 2026 Debre Markos Smart Meter Taxi & Delivery System. All rights reserved.",

    // Admin Modal
    modalBadge: "ADMIN ACCESS",
    modalTitle: "Municipal Dispatch",
    modalSubtitle: "Enter your credentials to manage fleet and tariffs.",
    modalEmailLabel: "Municipal Officer Email",
    modalPasswordLabel: "Password",
    modalDemoBtn: "⚡ Fill Demo Admin",
    modalSubmitBtn: "Sign In To Console",
    modalLoadingBtn: "Verifying...",
  },

  am: {
    // Brand
    brandName: "ደብረ ማርቆስ ታክሲ",
    brandSub: "የስማርት ሜትር ታክሲ እና የጥቅል ዕቃ ማድረሻ ሥርዓት",
    municipalTag: "ማዘጋጃ ቤት",

    // Header Nav
    navMeter: "ታክሲ ሜትር",
    navServices: "አገልግሎቶች",
    navGallery: "የተሽከርካሪ ጋሌሪ",
    navApps: "መተግበሪያዎች",
    navLandmarks: "158 መለያ ቦታዎች",
    navFaq: "ጥያቄና መልስ",
    navAdminPortal: "አድሚን ፖርታል",
    navLiveDispatch: "ቀጥታ መቆጣጠሪያ",

    // Ticker
    tickerText:
      "የደብረ ማርቆስ ከተማ አስተዳደር የትራንስፖርት መምሪያ • 158 መለያ ቦታዎች ተመዝግበዋል • $0.00 የውጭ ምንዛሬ ቁጠባ • ቀጥታ የባጃጅ ስምሪት በመስመር ላይ • ባለ 4 አሃዝ ሚስጥር ቁጥር የዕቃ ርክክብ • ይፋዊ የከተማ ትራንስፖርት ሥርዓት •",

    // Hero Section
    heroBadge: "ይፋዊ የማዘጋጃ ቤት የትራንስፖርት አውታር • ደብረ ማርቆስ",
    heroHeadline1: "ትክክለኛ ታሪፍ።",
    heroHeadlineHighlight: "ስማርት ሜትር።",
    heroHeadline2: "ያለ ምንም ንትርክ።",
    heroSubhead:
      "በምስራቅ ጎጃም የከተማ ትራንስፖርትን በቴክኖሎጂ እያዘመንን ነው። ለባለሶስት እግር ባጃጆች የተስተካከለ የብር ታሪፍ ሜትር፣ ደህንነቱ የተጠበቀ የጥቅል እቃ ማድረሻ እና ከውጭ ምንዛሬ ነጻ የሆነ የካርታ አሰራር።",
    heroFleetOnline: "ባጃጆች በሥራ ላይ",
    heroLandmarksIndexed: "158 የተመዘገቡ ቦታዎች",
    heroMapBilling: "0.00 ዶላር የካርታ ወጪ",
    heroCalculateBtn: "የጉዞ ታሪፍ አስላ",
    heroExploreAppsBtn: "መተግበሪያዎቹን ይመልከቱ",

    // Digital Taxi Meter Section
    meterBadge: "ይፋዊ የማዘጋጃ ቤት የታሪፍ ማስያዣ",
    meterTitle: "የቀጥታ ዲጂታል ታክሲ ሜትሩን ይሞክሩ",
    meterSubtitle:
      "ከደብረ ማርቆስ ከተማ መነሻ እና መድረሻ ቦታዎችን በመምረጥ ትክክለኛውን በኢትዮጵያ ብር የተሰላ የታሪፍ ዋጋ ይመልከቱ።",
    meterSelectService: "1. የአገልግሎት ዓይነት ይምረጡ",
    meterRideHailing: "ሰው ማጓጓዣ (Passenger Ride)",
    meterParcelDelivery: "ዕቃ ማድረስ (Parcel Delivery)",
    meterPickupLandmark: "2. የመነሻ ቦታ ይምረጡ (Pickup Landmark)",
    meterDropoffLandmark: "3. የመድረሻ ቦታ ይምረጡ (Dropoff Destination)",
    meterPickupPlaceholder: "-- የመነሻ ቦታ ይምረጡ --",
    meterDropoffPlaceholder: "-- የመድረሻ ቦታ ይምረጡ --",
    meterNightSurcharge: "የምሽት ሰዓት ታሪፍ (ከምሽቱ 2:00 ሰዓት በኋላ)",
    meterNightDescription:
      "ከምሽቱ 2:00 እስከ ንጋቱ 12:00 ሰዓት ድረስ የ25% የማዘጋጃ ቤት ምሽት ጭማሪ ተግባራዊ ይሆናል።",
    meterResetBtn: "ቦታዎችን አጽዳ",
    meterCalculatedReceipt: "የማዘጋጃ ቤት የታሪፍ ደረሰኝ",
    meterLiveMunicipalRate: "የደብረ ማርቆስ ትራንስፖርት መምሪያ የተረጋገጠ ታሪፍ",
    meterEstDistance: "የሚገመት ርቀት",
    meterEstTravelTime: "የሚወስደው የጉዞ ጊዜ",
    meterBaseFare: "የመነሻ ሜትር ክፍያ",
    meterDistanceCharge: "የኪሎሜትር ክፍያ",
    meterTimeCharge: "የቆይታ ደቂቃዎች ክፍያ",
    meterNightSurchargeFee: "የምሽት ጭማሪ (25%)",
    meterTotalFare: "ጠቅላላ ሕጋዊ የታሪፍ ዋጋ",
    meterPrintBtn: "ደረሰኝ አትም",
    meterPrintedSuccess: "ደረሰኙ ወደ ማተሚያ ተልኳል",

    // Before vs After Section
    impactBadge: "የሥርዓቱ ለውጥ እና የትራንስፖርት ማሻሻያ",
    impactTitle: "ከዚህ በፊት እና አሁን በደብረ ማርቆስ",
    impactSubtitle:
      "ስማርት ዲጂታል የታክሲ ሜትር ለከተማው ነዋሪዎች፣ ለነጋዴዎች እና ለባጃጅ አሽከርካሪዎች የዕለት ተዕለት ኑሮን እንዴት እንዳቃለለ ይመልከቱ።",
    beforeBadge: "ቀደም ሲል • ያልተስተካከለ ትራንስፖርት",
    beforeTitle: "ያልተገደበ የዋጋ ንትርክና ስጋት",
    before1Title: "የዘፈቀደ የዋጋ ጥያቄ፦",
    before1Desc: "አሽከርካሪዎች እንደ ዝናብ፣ ምሽት ወይም የተሳፋሪ ሁኔታ አይተው ያሻቸውን ዋጋ ይጠይቁ ነበር።",
    before2Title: "የዕቃ መጥፋት አደጋ፦",
    before2Desc: "ዕቃ በባጃጅ መላክ ምንም አይነት ዲጂታል መረጃ ስለሌለው ዕቃዎች በተደጋጋሚ ይጠፉ ነበር።",
    before3Title: "ውድ የውጭ ቴክኖሎጂ፦",
    before3Desc: "የጉግል ካርታ የሚጠይቁ አፖች በየወሩ በሺዎች የሚቆጠር የውጭ ምንዛሬ ዶላር ይጠይቃሉ።",
    afterBadge: "አሁን • ስማርት ሜትር ሥርዓት",
    afterTitle: "ትክክለኛ ስሌት እና አስተማማኝ ደህንነት",
    after1Title: "በሂሳብ የተሰላ የብር ታሪፍ፦",
    after1Desc: "ርቀት፣ መነሻ ክፍያ እና ደቂቃዎች ተሰልተው ጉዞ ከመጀመሩ በፊት ለተሳፋሪው በግልጽ ይታያሉ።",
    after2Title: "ባለ 4 አሃዝ ሚስጥር ቁጥር (PIN) ርክክብ፦",
    after2Desc: "ተቀባዩ ዕቃውን በአካል አይቶ ሚስጥር ቁጥሩን ለአሽከርካሪው ካልሰጠ ጉዞው አይዘጋም።",
    after3Title: "$0.00 የውጭ ካርታ ወጪ፦",
    after3Desc: "OpenStreetMap እና የሳተላይት ምስል የውጭ ምንዛሬን ሙሉ በሙሉ ያስቀራሉ።",

    // Motion Gallery Section
    galleryBadge: "የተሽከርካሪዎች እና የመንገዶች ጋሌሪ • VISUAL MOTION SHOWCASE",
    galleryTitle: "የደብረ ማርቆስ ከተማ ተንቀሳቃሽ ምስሎች",
    gallerySubtitle:
      "የከተማዋን ዋና ዋና መንገዶች፣ የባጃጅ ታክሲዎች እንቅስቃሴ እና የዕቃ ማድረሻ አገልግሎቶችን በተንቀሳቃሽ አኒሜሽን ይመልከቱ።",
    gallerySlideBtn: "ወደ ጎን አሸብልብ",
    galleryFadeBtn: "ለስላሳ እይታ",
    galleryPauseBtn: "አቁም",
    galleryPlayBtn: "በራሱ አጫውት",
    galleryPrevBtn: "ቀዳሚ ምስል",
    galleryNextBtn: "ቀጣይ ምስል",
    galleryFrameCount: "ምስል ከ 06",

    // Dual Service Section
    servicesBadge: "ዋና ዋና የትራንስፖርት ዘርፎች",
    servicesTitle: "ሁለት አገልግሎቶች። አንድ የከተማ መሰረተ ልማት።",
    servicesSubtitle:
      "ለደብረ ማርቆስ ነዋሪዎች እና ለንግዱ ማህበረሰብ ዕለታዊ እንቅስቃሴ ተብሎ የተዘጋጀ።",
    rideTitle: "ሰው ማጓጓዣ ታክሲ",
    rideAmTitle: "Passenger Ride Hailing",
    rideDesc: "ከየትኛውም የደብረ ማርቆስ ስፍራ ወደ 158ቱ መለያ ቦታዎች ፈጣን የባጃጅ ጥሪ አገልግሎት።",
    rideFeature1: "የአሽከርካሪው ቅጽበታዊ የጂፒኤስ (GPS) መገኛ ሥፍራ ክትትል",
    rideFeature2: "የአሽከርካሪ ፎቶ፣ የታርጋ ቁጥር እና የቀበሌ መታወቂያ ማረጋገጫ",
    rideFeature3: "በጥሬ ገንዘብ እና በቴሌብር (Telebirr) ያለ ምንም ተጨማሪ ክፍያ ክፍያ መፈጸም",
    rideTariffPill: "መነሻ ታሪፍ፡ 30 ብር • በኪ.ሜ፡ 15 ብር • በደቂቃ፡ 1 ብር",
    parcelTitle: "አስተማማኝ የጥቅል ዕቃ ማድረስ",
    parcelAmTitle: "Secure Parcel Delivery",
    parcelDesc: "ለችርቻሮ ዕቃዎች፣ ለሰነዶች እና ለመድኃኒቶች በሚስጥር ቁጥር የተቆለፈ የቀን ማድረሻ አገልግሎት።",
    parcelFeature1: "ዕቃው ሲላክ ለተቀባዩ ብቻ የሚደርስ ባለ 4 አሃዝ ሚስጥር ቁጥር",
    parcelFeature2: "ከተቀባዩ ጋር በቀጥታ በስልክ እና በማስታወሻ የመገኛ ቦታ መረጋገጥ",
    parcelFeature3: "ተቀባዩ ሚስጥር ቁጥሩን ሳያረጋግጥ አሽከርካሪው ጉዞውን መጨረስ አይችልም",
    parcelTariffPill: "መነሻ ታሪፍ፡ 40 ብር • በኪ.ሜ፡ 18 ብር • በፒን ኮድ የተጠበቀ",

    // Tri-Subsystem Section
    appsBadge: "የሶስቱ ክፍሎች ዲጂታል አሰራር",
    appsTitle: "ሶስት መተግበሪያዎች። አንድ ወጥ ቅንጅት።",
    appsSubtitle:
      "በፍላተር (Flutter) የሞባይል አፖች እና በኔክስት ጄኤስ (Next.js) ማዘጋጃ ቤት ድረ-ገጽ የተገነባ።",
    appTabPassenger: "1. የተሳፋሪ መተግበሪያ",
    appTabDriver: "2. የአሽከርካሪ መተግበሪያ",
    appTabAdmin: "3. የማዘጋጃ ቤት መቆጣጠሪያ",
    passengerClientTitle: "የተሳፋሪው ምቹ ተሞክሮ",
    passengerClientDesc:
      "በደብረ ማርቆስ የሚገኙ ተሳፋሪዎች የጎዳና ስም ሳይፈልጉ በሰከንዶች ውስጥ ባጃጅ መጥራት ወይም ዕቃ መላክ ይችላሉ።",
    driverClientTitle: "የአሽከርካሪው ዲጂታል ሜትር",
    driverClientDesc:
      "ለባጃጅ አሽከርካሪዎች ሙሉ ዲጂታል ሜትር፣ የጥሪ ማሳወቂያ፣ አቅጣጫ ጠቋሚ ካርታ እና የቀን ገቢ መመዝገቢያ ይሰጣል።",
    adminClientTitle: "የማዘጋጃ ቤት የቁጥጥር ማዕከል",
    adminClientDesc:
      "የደብረ ማርቆስ ከተማ አስተዳደር የትራንስፖርት መምሪያ ታሪፍ እንዲቆጣጠር፣ የባጃጆችን ስርጭት እንዲከታተል እና ሕጋዊነትን እንዲያረጋግጥ ያስችለዋል።",

    // Mapping Section
    mapBadge: "ከውጭ ምንዛሬ ነጻ የሆነ ቴክኖሎጂ",
    mapTitle: "100% ነፃ ካርታ። ዜሮ የጉግል ክፍያ።",
    mapDesc:
      "ቀጥታ ክፍት የሰብአዊ ካርታ መረጃን (OpenStreetMap) እና የኢኤስአርአይ (ESRI) የሳተላይት ምስሎችን በመጠቀም የደብረ ማርቆስ ስማርት ሜትር ታክሲ ወርሃዊ የዶላር ወጪን ሙሉ በሙሉ ያስቀራል—የማዘጋጃ ቤቱን በጀት ከውጭ ምንዛሬ እጥረት ይጠብቃል።",
    mapBillPill: "ወርሃዊ የካርታ ክፍያ",
    mapLandmarksPill: "የተመዘገቡ መለያ ቦታዎች",
    mapOfflinePill: "ኢንተርኔት ባይኖርም የሚሰራ ርቀት ስሌት",

    // Landmarks Section
    landmarksBadge: "የደብረ ማርቆስ ከተማ መለያ ቦታዎች ማውጫ",
    landmarksTitle: "158 የተመዘገቡ መለያ ቦታዎች",
    landmarksSubtitle:
      "ከቀበሌ 01 እስከ 08 ድረስ የሚገኙ የመንግስት መሥሪያ ቤቶችን፣ ኮሌጆችን፣ ሆስፒታሎችን እና የንግድ ማዕከላትን ይፈልጉ።",
    landmarksSearchPlaceholder:
      "መለያ ቦታዎችን በአማርኛ ወይም በእንግሊዝኛ ይፈልጉ (ለምሳሌ፡ ዩኒቨርሲቲ፣ ቀበሌ 01፣ ሆስፒታል)...",
    landmarksAllCat: "ሁሉም",
    landmarksAdminCat: "አስተዳደር",
    landmarksEduCat: "ትምህርት",
    landmarksTransportCat: "ትራንስፖርት",
    landmarksHealthCat: "ጤና",
    landmarksCommercialCat: "ንግድ",
    landmarksSportsCat: "ስፖርት",

    // Driver Vetting
    driverVettingBadge: "የማዘጋጃ ቤት ሕጋዊነት መመሪያ",
    driverVettingTitle: "ባለሶስት ደረጃ የአሽከርካሪ ማጣሪያ",
    driverVettingSubtitle:
      "የተሳፋሪዎችን እና የዕቃዎችን ደህንነት ለማረጋገጥ እያንዳንዱ አሽከርካሪ በትራንስፖርት መምሪያ በአካል ተገኝቶ ይመዘገባል።",
    doc1Title: "የቀበሌ ነዋሪነት መታወቂያ",
    doc1Desc: "በደብረ ማርቆስ ከቀበሌ 01 እስከ 08 ህጋዊ ነዋሪ መሆናቸውን የሚያረጋግጥ ማስረጃ።",
    doc2Title: "የንግድ መንጃ ፈቃድ",
    doc2Desc: "በክልሉ የትራንስፖርት ባለስልጣን የተሰጠ ህጋዊ የባለሶስት እግር ተሽከርካሪ መንጃ ፈቃድ።",
    doc3Title: "የባጃጁ የባለቤትነት ሊብሬ",
    doc3Desc: "ዋናው የተሽከርካሪ ሊብሬ እና የቅርብ ጊዜ የቴክኒክ ምርመራ ማረጋገጫ ማህተም።",
    doc4Title: "የማዘጋጃ ቤት ባጅ",
    doc4Desc: "ከማዘጋጃ ቤት የቁጥጥር ማዕከል እና ከተሳፋሪው አፕ ጋር የተገናኘ ይፋዊ ዲጂታል ባጅ ይሰጣል።",

    // FAQ
    faqBadge: "ደንቦች እና ማብራሪያዎች",
    faqTitle: "ተደጋግመው የሚጠየቁ ጥያቄዎች",
    faqSubtitle:
      "ከደብረ ማርቆስ ከተማ አስተዳደር የትራንስፖርት መምሪያ የተሰጡ ይፋዊ ምላሾች።",

    // Footer
    footerSubhead:
      "ለደብረ ማርቆስ ከተማ፣ ምስራቅ ጎጃም፣ አማራ ክልል፣ ኢትዮጵያ ተብሎ የተዘጋጀ ይፋዊ የከተማ ትራንስፖርት እና የጥቅል እቃ ማድረሻ መድረክ።",
    footerSupportDispatch: "የድጋፍ እና የአደጋ ጊዜ ስምሪት ስልክ፦",
    footerNavTitle: "የሥርዓቱ አሰሳ",
    footerTechTitle: "ቴክኒካዊ ብቃት",
    footerTechDesc:
      "በፍላተር (Flutter አንድሮይድ)፣ Next.js 14፣ Firebase የቅጽበት ዳታቤዝ፣ OpenStreetMap እና ESRI ሳተላይት ካርታ የተገነባ።",
    footerZeroBilledPill: "0.00 ዶላር የውጭ ወጪ • 100% የኢትዮጵያ ሉዓላዊ የካርታ አሰራር",
    footerCopyright:
      "© 2026 የደብረ ማርቆስ ስማርት ሜትር ታክሲ እና የዕቃ ማድረሻ ሥርዓት። መብቱ በሕግ የተጠበቀ ነው።",

    // Admin Modal
    modalBadge: "የአድሚን መግቢያ",
    modalTitle: "የማዘጋጃ ቤት መቆጣጠሪያ",
    modalSubtitle: "የተሽከርካሪዎችን ስምሪት እና ታሪፍ ለማስተዳደር ይግቡ።",
    modalEmailLabel: "የማዘጋጃ ቤት የሥራ ኢሜይል",
    modalPasswordLabel: "የይለፍ ቃል",
    modalDemoBtn: "⚡ የሙከራ አድሚን ሙላ",
    modalSubmitBtn: "ወደ መቆጣጠሪያው ግባ",
    modalLoadingBtn: "በማጣራት ላይ...",
  },
};

// FAQ data in both languages
export interface FaqItem {
  q: string;
  a: string;
}

export const faqsData: Record<Language, FaqItem[]> = {
  en: [
    {
      q: "How does the Debre Markos smart meter calculate the fare in Ethiopian Birr?",
      a: "The fare is strictly calibrated according to the official Debre Markos City Administration Transport Bureau formula: Base Fare (30 ETB for Ride / 40 ETB for Parcel) + 15 ETB per kilometer + 1 ETB per minute of travel. A regulated 25% night tariff applies after 8:00 PM to protect drivers while keeping costs transparent for passengers.",
    },
    {
      q: "Why does this system use OpenStreetMap and ESRI Satellite instead of Google Maps?",
      a: "Proprietary map services like Google Maps Platform require international credit cards and bill thousands of USD per month in foreign currency—a massive roadblock in Ethiopia. Our platform runs on 100% free OpenStreetMap HOT and ESRI Photorealistic Satellite layers, operating at $0.00 USD forever with zero foreign currency drain.",
    },
    {
      q: "How does the 4-Digit PIN handshake protect parcel deliveries?",
      a: "When a sender dispatches a package via 'ዕቃ ማድረስ' (Parcel Delivery), the system generates a secure, randomized 4-digit security PIN delivered exclusively to the designated recipient. The Bajaj driver cannot complete the trip or collect payment until the recipient physically inspects the package and provides the PIN to unlock delivery settlement.",
    },
    {
      q: "How does the system geolocate pickup points without formal house numbers?",
      a: "Debre Markos lacks formal numeric street addresses. Our team surveyed and pre-geocoded 158 prominent city landmarks across Kebele 01 through 08. The passenger app features Amharic and English phonetics and an offline Haversine auto-snap engine that instantly pins users to the nearest known landmark.",
    },
    {
      q: "What credentials are required for a Bajaj driver to register?",
      a: "Every registered driver must be formally vetted by the Debre Markos Municipal Transport Bureau. Registration requires a verified Kebele Resident ID card, a commercial driving license, and the official vehicle ownership Libre card. Every Bajaj is assigned a municipal badge number tracked in real time.",
    },
  ],
  am: [
    {
      q: "የደብረ ማርቆስ ስማርት ሜትር የጉዞ ታሪፍን በኢትዮጵያ ብር እንዴት ያሰላል?",
      a: "ታሪፉ የሚሰላው በደብረ ማርቆስ ከተማ አስተዳደር ትራንስፖርት መምሪያ ይፋዊ ቀመር መሰረት ነው፡ የመነሻ ታሪፍ (ለሰው 30 ብር / ለዕቃ 40 ብር) + በኪሎሜትር 15 ብር + በደቂቃ 1 ብር። ከምሽቱ 2:00 ሰዓት በኋላ የአሽከርካሪዎችን ድካም ለማካካስ እና ለተሳፋሪዎች ግልጽነት ለመፍጠር የ25% የምሽት ታሪፍ ጭማሪ ይደረጋል።",
    },
    {
      q: "ይህ ሥርዓት ከጉግል ካርታ ይልቅ OpenStreetMap እና ESRI ሳተላይትን ለምን ይጠቀማል?",
      a: "እንደ ጎግል ካርታ ያሉ የውጭ መድረኮች አለም አቀፍ የቪዛ/ማስተርካርድ ክሬዲት ካርድ እና በየወሩ በሺዎች የሚቆጠር የዶላር የውጭ ምንዛሬ ክፍያ ይጠይቃሉ። የእኛ መድረክ ሙሉ በሙሉ ነፃ በሆኑት OpenStreetMap እና የሳተላይት ምስሎች ላይ ስለሚሰራ ለዘለቄታው $0.00 ወጪ በማድረግ የሀገርን የውጭ ምንዛሬ ይጠብቃል።",
    },
    {
      q: "ባለ 4 አሃዝ ሚስጥር ቁጥር (PIN) የዕቃ ማድረስ አገልግሎትን እንዴት ይጠብቃል?",
      a: "አንድ ላኪ በ'ዕቃ ማድረስ' አማራጭ ጥቅል ሲልክ፣ ሲስተሙ ለተቀባዩ ብቻ የሚደርስ የደህንነት ባለ 4 አሃዝ ሚስጥር ቁጥር ያመነጫል። የባጃጅ አሽከርካሪው ተቀባዩ በአካል ዕቃውን አይቶ ይህን ሚስጥር ቁጥር እስካልሰጠው ድረስ ጉዞውን መጨረስም ሆነ ክፍያውን መውሰድ አይችልም።",
    },
    {
      q: "የቤት ቁጥር በሌለበት ከተማ ውስጥ ሲስተሙ የመነሻ እና መድረሻ ቦታዎችን እንዴት ያውቃል?",
      a: "ደብረ ማርቆስ መደበኛ የቤት ቁጥር የላትም። ቡድናችን ከቀበሌ 01 እስከ 08 ድረስ የሚገኙ 158 ታዋቂ መለያ ቦታዎችን በካርታ መዝግቧል። የተሳፋሪው አፕ በአማርኛ እና በእንግሊዝኛ የድምጽ ፍለጋ ያለው ሲሆን፣ ተጠቃሚው ካለበት ቦታ ቅርብ ወደሆነው መለያ ቦታ በሰከንዶች ውስጥ በራስ-ሰር ያገናኘዋል።",
    },
    {
      q: "አንድ የባጃጅ አሽከርካሪ ለመመዝገብ ምን አይነት ማስረጃዎች ያስፈልጉታል?",
      a: "እያንዳንዱ አሽከርካሪ በደብረ ማርቆስ ማዘጋጃ ቤት ትራንስፖርት መምሪያ በአካል ተረጋግጦ ይመዘገባል። ህጋዊ የቀበሌ ነዋሪነት መታወቂያ፣ የንግድ መንጃ ፈቃድ እና ዋናው የተሽከርካሪው የባለቤትነት ሊብሬ መቅረብ አለባቸው። እያንዳንዱ ባጃጅ በማዘጋጃ ቤቱ ክትትል የሚደረግበት ልዩ መለያ ቁጥር ይሰጠዋል።",
    },
  ],
};
